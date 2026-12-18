import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/prestataire_detail.dart';
import '../models/prestataire_filters.dart';
import '../models/prestataire_page.dart';

class PrestataireService {
  PrestataireService(this._api);
  final ApiClient _api;

  Future<PrestatairePage> rechercher({
    PrestataireFilters filters = const PrestataireFilters(),
    int page = 0,
    int taille = 20,
  }) async {
    final query = filters.toQueryParameters(page: page, taille: taille);
    final path =
        Uri(path: ApiEndpoints.prestataires, queryParameters: query).toString();
    final json = await _api.get(path, auth: true);
    return PrestatairePage.fromJson(json);
  }

  Future<PrestataireDetail> obtenirFiche(String id) async {
    final json = await _api.get(ApiEndpoints.prestataire(id), auth: true);
    return PrestataireDetail.fromJson(json);
  }

  Future<Map<String, dynamic>> ouvrirConversation(String destinataireId) {
    return _api.post(
      ApiEndpoints.openConversation,
      auth: true,
      body: {'destinataireId': destinataireId},
    );
  }
}
