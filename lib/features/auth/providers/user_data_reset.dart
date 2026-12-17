import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../modules/client/providers/client_project_provider.dart';
import '../../partner/providers/partner_providers.dart';
import '../../profile/providers/profile_provider.dart';

/// Vide toutes les données mises en cache d'un utilisateur.
///
/// À appeler à la connexion, à l'inscription et à la déconnexion : sans ça,
/// l'app peut réafficher les données du compte précédent (ou une erreur
/// gardée en cache) alors que le web, lui, recharge tout.
void resetUserData(Ref ref) {
  ref.invalidate(currentProfileProvider);
  ref.invalidate(compteProvider);
  ref.invalidate(notificationsProvider);
  ref.invalidate(openProjectsProvider);
  ref.invalidate(clientProjectsProvider);
  ref.invalidate(projectDetailsProvider);
  ref.invalidate(projectQuotesProvider);
  ref.invalidate(clientProposalsProvider);
  ref.invalidate(proMissionsProvider);
  ref.invalidate(proOffersProvider);
  ref.invalidate(proRatingProvider);
}
