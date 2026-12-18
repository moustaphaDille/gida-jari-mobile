import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../storage/token_storage.dart';
import 'api_endpoints.dart';
import 'api_exception.dart';

/// Client HTTP unique de l'application (même backend que le web).
///
/// Toutes les méthodes passent par [_request] : un seul endroit gère le
/// Bearer token, le renouvellement du token (une seule fois par requête) et
/// la lecture des erreurs `{erreur, message}` du backend.
class ApiClient {
  ApiClient(this._tokenStorage, {http.Client? client})
      : _client = client ?? http.Client();

  final TokenStorage _tokenStorage;
  final http.Client _client;

  // Render (offre gratuite) peut mettre ~50 s à se réveiller
  static const _timeout = Duration(seconds: 60);

  // Refresh en cours (partagé entre requêtes simultanées)
  Future<bool>? _refreshing;

  // ---------------------------------------------------------------------------
  // API publique
  // ---------------------------------------------------------------------------

  /// GET qui renvoie un objet JSON.
  Future<Map<String, dynamic>> get(String path, {bool auth = false}) async {
    return _asMap(await _request('GET', path, auth: auth));
  }

  /// GET qui renvoie une liste JSON (ou une page `{elements: [...]}`).
  Future<List<dynamic>> getList(String path, {bool auth = false}) async {
    return _asList(await _request('GET', path, auth: auth));
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    return _asMap(await _request('POST', path, body: body ?? {}, auth: auth));
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? body,
    bool auth = false,
  }) async {
    return _asMap(await _request('PATCH', path, body: body ?? {}, auth: auth));
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    return _asMap(await _request('PUT', path, body: body ?? {}, auth: auth));
  }

  Future<Map<String, dynamic>> delete(String path, {bool auth = false}) async {
    return _asMap(await _request('DELETE', path, auth: auth));
  }

  /// Envoi d'un fichier (multipart) : renvoie le JSON, dont l'URL du fichier.
  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required String filePath,
    String field = 'fichier',
  }) async {
    try {
      var token = await _tokenStorage.readAccessToken();
      if (token == null) throw _sessionExpired();
      var streamed = await _sendMultipart(path, filePath, field, token);
      if (streamed.statusCode == 401) {
        if (!await _refreshTokens()) throw _sessionExpired();
        token = await _tokenStorage.readAccessToken() ?? '';
        streamed = await _sendMultipart(path, filePath, field, token);
      }
      final body = await streamed.stream.bytesToString();
      return _asMap(_decode(http.Response(body, streamed.statusCode)));
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } on TimeoutException {
      throw ApiException('Le serveur met trop de temps à répondre');
    } on http.ClientException {
      throw ApiException('Erreur réseau, réessaie');
    }
  }

  // ---------------------------------------------------------------------------
  // Requête commune
  // ---------------------------------------------------------------------------

  Future<dynamic> _request(
    String method,
    String path, {
    Object? body,
    bool auth = false,
  }) async {
    try {
      var response = await _send(method, path, body, auth: auth);

      // Access token expiré : on le renouvelle UNE fois puis on rejoue.
      if (auth && response.statusCode == 401) {
        final refreshed = await _refreshTokens();
        if (!refreshed) throw _sessionExpired();
        response = await _send(method, path, body, auth: auth);
        if (response.statusCode == 401) {
          await _tokenStorage.clear();
          throw _sessionExpired();
        }
      }

      return _decode(response);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } on TimeoutException {
      throw ApiException('Le serveur met trop de temps à répondre');
    } on http.ClientException {
      throw ApiException('Erreur réseau, réessaie');
    }
  }

  Future<http.Response> _send(
    String method,
    String path,
    Object? body, {
    required bool auth,
  }) async {
    String? token;
    if (auth) {
      token = await _tokenStorage.readAccessToken();
      if (token == null) throw _sessionExpired();
    }

    final request =
        http.Request(method, Uri.parse('${ApiEndpoints.baseUrl}$path'))
          ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final response = await http.Response.fromStream(
      await _client.send(request).timeout(_timeout),
    );
    if (kDebugMode) {
      debugPrint('[API] $method $path -> ${response.statusCode}');
    }
    return response;
  }

  Future<http.StreamedResponse> _sendMultipart(
    String path,
    String filePath,
    String field,
    String token,
  ) async {
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiEndpoints.baseUrl}$path'),
    )
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      })
      ..files.add(await http.MultipartFile.fromPath(field, filePath));
    return _client.send(req).timeout(_timeout);
  }

  // ---------------------------------------------------------------------------
  // Renouvellement du token
  // ---------------------------------------------------------------------------

  Future<bool> _refreshTokens() {
    return _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);
  }

  Future<bool> _doRefresh() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null) return false;

    try {
      final response = await _client
          .post(
            Uri.parse('${ApiEndpoints.baseUrl}${ApiEndpoints.refresh}'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final json =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        await _tokenStorage.saveTokens(
          accessToken: json['accessToken'] as String,
          refreshToken: json['refreshToken'] as String,
        );
        return true;
      }

      // Refresh token refusé : la session est vraiment finie
      if (response.statusCode == 401 || response.statusCode == 403) {
        await _tokenStorage.clear();
      }
      return false;
    } catch (_) {
      // Problème réseau : on garde les tokens, l'utilisateur peut réessayer
      return false;
    }
  }

  ApiException _sessionExpired() => ApiException(
        'Session expirée, reconnecte-toi',
        code: 'SESSION_EXPIRED',
        statusCode: 401,
      );

  // ---------------------------------------------------------------------------
  // Lecture des réponses
  // ---------------------------------------------------------------------------

  /// Décode le corps JSON ; lève [ApiException] si le statut n'est pas 2xx.
  dynamic _decode(http.Response response) {
    final raw = utf8.decode(response.bodyBytes);
    dynamic decoded;
    if (raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        decoded = null; // corps non JSON
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final json =
        decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    throw ApiException(
      (json['message'] ?? 'Erreur ${response.statusCode}').toString(),
      code: json['erreur']?.toString(),
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _asMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is List) return {'items': decoded};
    return <String, dynamic>{};
  }

  List<dynamic> _asList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map<String, dynamic>) {
      // Réponses paginées du backend : {elements: [...]}
      final page = decoded['elements'] ?? decoded['content'];
      if (page is List) return page;
    }
    if (decoded == null) return <dynamic>[];
    throw ApiException('Réponse serveur invalide');
  }
}
