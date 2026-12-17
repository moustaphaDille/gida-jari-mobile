import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/json_utils.dart';
import '../../../modules/client/models/client_project.dart';

/// Note moyenne reçue par un utilisateur (avis des clients).
class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  final double average;
  final int count;
}

/// Données de l'espace Artisan / Architecte-Ingénieur (mêmes appels que le web).
class ProfessionalService {
  ProfessionalService(this._api);

  final ApiClient _api;

  /// Chantiers confiés au professionnel : `GET /api/missions` (ProjetVue).
  Future<List<ProjectView>> missions() async {
    final items = await _api.getList(ApiEndpoints.missions, auth: true);
    return jMapList(items).map(ProjectView.fromJson).toList();
  }

  /// Devis envoyés (artisan, entreprise BTP).
  Future<List<Map<String, dynamic>>> mesDevis() async {
    final items = await _api.getList(ApiEndpoints.mesDevis, auth: true);
    return jMapList(items);
  }

  /// Propositions d'études envoyées (architecte / ingénieur).
  Future<List<Map<String, dynamic>>> mesPropositions() async {
    final items = await _api.getList(ApiEndpoints.mesPropositions, auth: true);
    return jMapList(items);
  }

  /// Crée puis envoie une proposition d'étude pour un projet.
  Future<Map<String, dynamic>> soumettreProposition({
    required String projetId,
    required String titre,
    String? description,
    String? delai,
    required List<Map<String, dynamic>> phases,
  }) async {
    final proposition = await _api.post(
      '/api/experts/propositions',
      auth: true,
      body: {
        'projetId': projetId,
        'titre': titre,
        if (description != null && description.isNotEmpty)
          'description': description,
        if (delai != null && delai.isNotEmpty) 'delai': delai,
        'phases': phases,
      },
    );

    final id = proposition['id']?.toString();
    if (id == null || id.isEmpty) {
      throw StateError('La proposition a été créée sans identifiant.');
    }

    return await _api.post(
      '/api/experts/propositions/$id/envoyer',
      auth: true,
      body: {},
    );
  }

  Future<RatingSummary> rating(String userId) async {
    final items =
        await _api.getList('/api/notations/utilisateur/$userId', auth: true);
    final scores = jMapList(items)
        .where((n) => n['masque'] != true && n['scoreGlobal'] != null)
        .map((n) => jDouble(n['scoreGlobal']))
        .toList();
    if (scores.isEmpty) return const RatingSummary(average: 0, count: 0);
    final avg = scores.reduce((a, b) => a + b) / scores.length;
    return RatingSummary(average: avg, count: scores.length);
  }
}
