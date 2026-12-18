import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/features/auth/providers/auth_providers.dart';
import 'package:gida_jari_mobile/features/partner/services/partner_services.dart';
import 'package:gida_jari_mobile/features/partner/services/professional_service.dart';
import 'package:gida_jari_mobile/modules/client/models/client_project.dart';

final btpServiceProvider =
    Provider<BtpService>((ref) => BtpService(ref.watch(apiClientProvider)));

final ongServiceProvider =
    Provider<OngService>((ref) => OngService(ref.watch(apiClientProvider)));

final fournisseurServiceProvider = Provider<FournisseurService>(
    (ref) => FournisseurService(ref.watch(apiClientProvider)));

final messagerieServiceProvider = Provider<MessagerieService>(
    (ref) => MessagerieService(ref.watch(apiClientProvider)));

final kycServiceProvider =
    Provider<KycService>((ref) => KycService(ref.watch(apiClientProvider)));

final portfolioServiceProvider = Provider<PortfolioService>(
    (ref) => PortfolioService(ref.watch(apiClientProvider)));

final fichierServiceProvider = Provider<FichierService>(
    (ref) => FichierService(ref.watch(apiClientProvider)));

// --- Espace Artisan / Architecte-Ingénieur ---------------------------------------

final professionalServiceProvider = Provider<ProfessionalService>(
    (ref) => ProfessionalService(ref.watch(apiClientProvider)));

/// Chantiers confiés au professionnel.
final proMissionsProvider = FutureProvider<List<ProjectView>>(
  (ref) => ref.watch(professionalServiceProvider).missions(),
);

/// Devis (artisan) ou propositions d'études (architecte) envoyés.
final proOffersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final storage = ref.watch(tokenStorageProvider);
  final type = await storage.readProfileType();
  final service = ref.watch(professionalServiceProvider);
  if (type == 'INGENIEUR_ARCHITECTE') return service.mesPropositions();
  return service.mesDevis();
});

final proRatingProvider = FutureProvider<RatingSummary>((ref) async {
  final id = await ref.watch(tokenStorageProvider).readUserId();
  if (id == null || id.isEmpty)
    return const RatingSummary(average: 0, count: 0);
  return ref.watch(professionalServiceProvider).rating(id);
});
