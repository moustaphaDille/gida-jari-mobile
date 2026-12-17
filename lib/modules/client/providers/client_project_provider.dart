import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/providers/auth_providers.dart';
import '../models/client_models.dart';
import '../models/client_project.dart';
import '../services/client_project_service.dart';

final clientProjectServiceProvider = Provider<ClientProjectService>(
  (ref) => ClientProjectService(ref.watch(apiClientProvider)),
);

/// Compte connecté (nom, notifications non lues, score...).
final compteProvider = FutureProvider<Compte>(
  (ref) => ref.watch(clientProjectServiceProvider).getCompte(),
);

final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) => ref.watch(clientProjectServiceProvider).getNotifications(),
);

final openProjectsProvider = FutureProvider<List<ClientProject>>(
  (ref) => ref.watch(clientProjectServiceProvider).getOpenProjects(),
);

/// « Mes projets » : projet + séquestre, comme le tableau de bord du web.
final clientProjectsProvider = FutureProvider<List<ProjectView>>(
  (ref) => ref.watch(clientProjectServiceProvider).getClientProjects(),
);

final projectDetailsProvider =
    FutureProvider.family<ProjectView, String>((ref, projectId) {
  return ref.watch(clientProjectServiceProvider).getProjectDetails(projectId);
});

final projectQuotesProvider =
    FutureProvider.family<List<QuoteView>, String>((ref, projectId) {
  return ref.watch(clientProjectServiceProvider).getQuotes(projectId);
});

final clientProposalsProvider = FutureProvider<List<StudyProposal>>(
  (ref) => ref.watch(clientProjectServiceProvider).getProposals(),
);
