import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/partner/services/partner_services.dart';
import '../models/prestataire.dart';
import '../models/prestataire_filters.dart';
import '../providers/prestataire_provider.dart';
import 'prestataire_detail_screen.dart';
import '../../../shared/widgets/app_snackbar.dart';

class PrestataireSearchScreen extends ConsumerStatefulWidget {
  const PrestataireSearchScreen({super.key});

  @override
  ConsumerState<PrestataireSearchScreen> createState() =>
      _PrestataireSearchScreenState();
}

class _PrestataireSearchScreenState
    extends ConsumerState<PrestataireSearchScreen> {
  String? _type;
  final _metierController = TextEditingController();
  final _zoneController = TextEditingController();
  bool? _verifie;
  bool? _disponible;
  double? _noteMin;
  bool _filtersExpanded = true;
  int _page = 0;
  final List<Prestataire> _more = [];
  bool _loadingMore = false;
  bool _hasMore = false;

  PrestataireFilters get _filters => PrestataireFilters(
        type: _type,
        metier: _metierController.text.trim().isEmpty
            ? null
            : _metierController.text.trim(),
        zone: _zoneController.text.trim().isEmpty
            ? null
            : _zoneController.text.trim(),
        verifie: _verifie,
        disponible: _disponible,
        noteMin: _noteMin,
      );

  void _applyFilters() {
    setState(() {
      _page = 0;
      _more.clear();
      _hasMore = false;
    });
  }

  Future<void> _loadMore(bool hasMore) async {
    if (!hasMore || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final nextPage = _page + 1;
      final result = await ref.read(prestatairesProvider(
        PrestataireSearchQuery(filters: _filters, page: nextPage),
      ).future);
      if (!mounted) return;
      setState(() {
        _page = nextPage;
        _more.addAll(result.elements);
        _hasMore = result.voirPlus;
      });
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(context, 'Impossible de charger la suite : $error');
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  void dispose() {
    _metierController.dispose();
    _zoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = PrestataireSearchQuery(filters: _filters);
    final result = ref.watch(prestatairesProvider(query));
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Trouver un professionnel')),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _more.clear());
          ref.invalidate(prestatairesProvider(query));
          await ref.read(prestatairesProvider(query).future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _buildFilters(context),
            const SizedBox(height: 18),
            Text('Professionnels',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            result.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => _MessageState(
                icon: Icons.wifi_off_rounded,
                message: error.toString(),
                actionLabel: 'Réessayer',
                onAction: () => ref.invalidate(prestatairesProvider(query)),
              ),
              data: (page) {
                final professionals = [...page.elements, ..._more];
                if (professionals.isEmpty) {
                  return const _MessageState(
                    icon: Icons.search_off_rounded,
                    message: 'Aucun professionnel ne correspond à ces filtres.',
                  );
                }
                return Column(
                  children: [
                    ...professionals.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _PrestataireCard(
                            prestataire: item,
                            onTap: () async {
                              final contacted =
                                  await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => PrestataireDetailScreen(
                                      prestataireId: item.id),
                                ),
                              );
                              if (contacted == true && context.mounted) {
                                Navigator.of(context).pop(true);
                              }
                            },
                          ),
                        )),
                    if (_page == 0 ? page.voirPlus : _hasMore)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: OutlinedButton(
                          onPressed: _loadingMore
                              ? null
                              : () => _loadMore(page.voirPlus),
                          child: _loadingMore
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Voir plus'),
                        ),
                      ),
                    Text('${professionals.length} professionnel(s) affiché(s)',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => _filtersExpanded = !_filtersExpanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.tune_rounded,
                        color: colors.onPrimaryContainer),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Filtres de recherche',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Réinitialiser',
                    onPressed: () {
                      setState(() {
                        _type = null;
                        _metierController.clear();
                        _zoneController.clear();
                        _verifie = null;
                        _disponible = null;
                        _noteMin = null;
                        _page = 0;
                        _more.clear();
                        _hasMore = false;
                      });
                    },
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  Icon(
                    _filtersExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                  ),
                ],
              ),
            ),
          ),
          if (_filtersExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _metierController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _applyFilters(),
                    decoration: InputDecoration(
                      hintText: 'Métier, spécialité...',
                      prefixIcon: const Icon(Icons.construction_outlined),
                      filled: true,
                      fillColor: colors.surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _zoneController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _applyFilters(),
                    decoration: InputDecoration(
                      hintText: 'Ville ou zone',
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      suffixIcon: IconButton(
                        onPressed: _applyFilters,
                        icon: const Icon(Icons.search_rounded),
                      ),
                      filled: true,
                      fillColor: colors.surfaceContainerLow,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Type',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: 'Tous',
                        selected: _type == null,
                        onTap: () => setState(() {
                          _type = null;
                          _page = 0;
                          _more.clear();
                        }),
                      ),
                      _FilterChip(
                        label: 'Artisans',
                        selected: _type == 'ARTISAN',
                        onTap: () => setState(() {
                          _type = 'ARTISAN';
                          _page = 0;
                          _more.clear();
                        }),
                      ),
                      _FilterChip(
                        label: 'Ingénieurs',
                        selected: _type == 'INGENIEUR_ARCHITECTE',
                        onTap: () => setState(() {
                          _type = 'INGENIEUR_ARCHITECTE';
                          _page = 0;
                          _more.clear();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Autres critères',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: 'Vérifiés',
                        selected: _verifie == true,
                        onTap: () => setState(() {
                          _verifie = _verifie == true ? null : true;
                          _page = 0;
                          _more.clear();
                        }),
                      ),
                      _FilterChip(
                        label: 'Disponibles',
                        selected: _disponible == true,
                        onTap: () => setState(() {
                          _disponible = _disponible == true ? null : true;
                          _page = 0;
                          _more.clear();
                        }),
                      ),
                      _FilterChip(
                        label: 'Notés 4+',
                        selected: _noteMin == 4,
                        onTap: () => setState(() {
                          _noteMin = _noteMin == 4 ? null : 4;
                          _page = 0;
                          _more.clear();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _applyFilters,
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('Afficher les résultats'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? colors.onPrimary : colors.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _PrestataireCard extends StatelessWidget {
  const _PrestataireCard({required this.prestataire, required this.onTap});
  final Prestataire prestataire;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photo = urlComplete(prestataire.photoUrl);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: colors.primaryContainer,
                backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
                child: photo.isEmpty
                    ? Icon(
                        prestataire.type == 'ARTISAN'
                            ? Icons.construction_rounded
                            : Icons.architecture_rounded,
                        size: 28,
                        color: colors.onPrimaryContainer,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(prestataire.nom,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(_typeLabel(prestataire.type),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colors.primary)),
                    if (prestataire.metier != null)
                      Text(prestataire.metier!,
                          style: Theme.of(context).textTheme.bodyMedium),
                    if (prestataire.zone != null)
                      Text(prestataire.zone!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 4, children: [
                      if (prestataire.noteMoyenne != null)
                        _InfoChip(
                            icon: Icons.star_rounded,
                            label:
                                '${prestataire.noteMoyenne!.toStringAsFixed(1)} (${prestataire.nombreAvis})'),
                      if (prestataire.badges.contains('TELEPHONE_VERIFIE'))
                        const _InfoChip(
                            icon: Icons.verified_outlined,
                            label: 'Téléphone vérifié'),
                      if (prestataire.disponible == true)
                        const _InfoChip(
                            icon: Icons.check_circle_outline,
                            label: 'Disponible'),
                      if (prestataire.disponible == false)
                        const _InfoChip(
                            icon: Icons.schedule, label: 'Indisponible'),
                    ]),
                    if (prestataire.libelleNote != null) ...[
                      const SizedBox(height: 4),
                      Text(prestataire.libelleNote!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant)),
                    ],
                  ])),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.chevron_right_rounded, size: 20),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  static String _typeLabel(String type) => switch (type) {
        'ARTISAN' => 'Artisan',
        'INGENIEUR_ARCHITECTE' => 'Architecte / Ingénieur',
        'ENTREPRISE_BTP' => 'Entreprise BTP',
        'FOURNISSEUR_MATERIAUX' => 'Fournisseur de matériaux',
        _ => type,
      };
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Chip(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        avatar: Icon(icon, size: 15),
        label: Text(label),
        padding: EdgeInsets.zero,
      );
}

class _MessageState extends StatelessWidget {
  const _MessageState(
      {required this.icon,
      required this.message,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        child: Column(children: [
          Icon(icon,
              size: 42, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      );
}
