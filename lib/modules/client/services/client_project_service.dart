import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/json_utils.dart';
import '../models/client_models.dart';
import '../models/client_project.dart';

/// Appels réseau du profil Client — mêmes endpoints que le web.
class ClientProjectService {
  ClientProjectService(this._api);

  final ApiClient _api;

  // --- Compte / notifications -------------------------------------------------

  Future<Compte> getCompte() async {
    final json = await _api.get(ApiEndpoints.compteMoi, auth: true);
    return Compte.fromJson(json);
  }

  Future<List<AppNotification>> getNotifications() async {
    final items = await _api.getList(ApiEndpoints.notifications, auth: true);
    return jMapList(items).map(AppNotification.fromJson).toList();
  }

  Future<void> markNotificationsRead() async {
    await _api.post(ApiEndpoints.notificationsLues, auth: true);
  }

  // --- Projets ------------------------------------------------------------------

  /// Projets publiés, sans prestataire (vitrine des professionnels).
  Future<List<ClientProject>> getOpenProjects() async {
    final items = await _api.getList(ApiEndpoints.openProjects, auth: true);
    return jMapList(items).map((e) => ProjectView.fromJson(e).project).toList();
  }

  /// « Mes projets » du client : liste de `ProjetVue` (projet + séquestre).
  Future<List<ProjectView>> getClientProjects() async {
    final items = await _api.getList(ApiEndpoints.clientProjects, auth: true);
    return jMapList(items).map(ProjectView.fromJson).toList();
  }

  Future<ProjectView> getProjectDetails(String projectId) async {
    final json = await _api.get(ApiEndpoints.project(projectId), auth: true);
    return ProjectView.fromJson(json);
  }

  Future<Map<String, dynamic>> createProject({
    required String titre,
    required String description,
    required String typeProjet,
    required String localisation,
    required int budgetEstimeFcfa,
    required List<Map<String, dynamic>> jalons,
  }) {
    return _api.post(
      ApiEndpoints.clientProjects,
      auth: true,
      body: {
        'titre': titre,
        'description': description,
        'typeProjet': typeProjet,
        'localisation': localisation,
        'budgetEstimeFcfa': budgetEstimeFcfa,
        'jalons': jalons,
      },
    );
  }

  Future<Map<String, dynamic>> publishProject(String projectId) {
    final normalizedId = projectId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(
          projectId, 'projectId', 'ne peut pas être vide');
    }
    return _api.post(
      ApiEndpoints.publishClientProject(normalizedId),
      auth: true,
    );
  }

  Future<Map<String, dynamic>> withdrawProject(String projectId) {
    return _api.post(ApiEndpoints.withdrawClientProject(projectId.trim()),
        auth: true);
  }

  // --- Devis reçus --------------------------------------------------------------

  Future<List<QuoteView>> getQuotes(String projectId) async {
    final items =
        await _api.getList(ApiEndpoints.devisDuProjet(projectId), auth: true);
    return jMapList(items).map(QuoteView.fromJson).toList();
  }

  Future<void> acceptQuote(String quoteId) async {
    await _api.post(ApiEndpoints.accepterDevis(quoteId), auth: true);
  }

  Future<void> refuseQuote(String quoteId) async {
    await _api.post(ApiEndpoints.refuserDevis(quoteId), auth: true);
  }

  // --- Jalons ---------------------------------------------------------------------

  Future<void> validateMilestone(String milestoneId) async {
    await _api.post(ApiEndpoints.validerJalon(milestoneId), auth: true);
  }

  Future<void> rejectMilestone(String milestoneId, String motif) async {
    await _api.post(
      ApiEndpoints.rejeterJalon(milestoneId),
      auth: true,
      body: {'motif': motif},
    );
  }

  // --- Propositions d'études ------------------------------------------------------

  Future<List<StudyProposal>> getProposals() async {
    final items =
        await _api.getList(ApiEndpoints.clientPropositions, auth: true);
    return jMapList(items).map(StudyProposal.fromJson).toList();
  }

  /// [decision] : `accepter` ou `refuser`.
  Future<void> decideProposal(String id, String decision) async {
    await _api.post(ApiEndpoints.deciderProposition(id, decision), auth: true);
  }
}
