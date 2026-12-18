import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/providers/auth_providers.dart';
import '../models/prestataire_detail.dart';
import '../models/prestataire_filters.dart';
import '../models/prestataire_page.dart';
import '../services/prestataire_service.dart';

final prestataireServiceProvider = Provider<PrestataireService>(
  (ref) => PrestataireService(ref.watch(apiClientProvider)),
);

final prestatairesProvider =
    FutureProvider.family<PrestatairePage, PrestataireSearchQuery>(
  (ref, query) => ref.watch(prestataireServiceProvider).rechercher(
        filters: query.filters,
        page: query.page,
      ),
);

final prestataireDetailProvider =
    FutureProvider.family<PrestataireDetail, String>(
  (ref, id) => ref.watch(prestataireServiceProvider).obtenirFiche(id),
);

class PrestataireSearchQuery {
  const PrestataireSearchQuery({required this.filters, this.page = 0});
  final PrestataireFilters filters;
  final int page;

  @override
  bool operator ==(Object other) =>
      other is PrestataireSearchQuery &&
      other.page == page &&
      other.filters.type == filters.type &&
      other.filters.metier == filters.metier &&
      other.filters.zone == filters.zone &&
      other.filters.verifie == filters.verifie &&
      other.filters.noteMin == filters.noteMin &&
      other.filters.disponible == filters.disponible;

  @override
  int get hashCode => Object.hash(filters.type, filters.metier, filters.zone,
      filters.verifie, filters.noteMin, filters.disponible, page);
}
