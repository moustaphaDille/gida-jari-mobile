import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/partner/services/partner_services.dart';
import '../../../shared/widgets/partner_actions.dart';
import '../models/prestataire_detail.dart';
import '../providers/prestataire_provider.dart';

class PrestataireDetailScreen extends ConsumerWidget {
  const PrestataireDetailScreen({super.key, required this.prestataireId});
  final String prestataireId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(prestataireDetailProvider(prestataireId));
    return Scaffold(
      appBar: AppBar(title: const Text('Profil professionnel')),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 12),
              Text(error.toString(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(prestataireDetailProvider(prestataireId)),
                  child: const Text('Réessayer')),
            ]),
          ),
        ),
        data: (value) => _DetailContent(detail: value),
      ),
    );
  }
}

class _DetailContent extends ConsumerWidget {
  const _DetailContent({required this.detail});
  final PrestataireDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = detail.carte;
    final colors = Theme.of(context).colorScheme;
    final photo = urlComplete(item.photoUrl);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Card(
            child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: colors.surfaceContainerHighest,
              backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
              child: photo.isEmpty
                  ? Icon(
                      item.type == 'ARTISAN'
                          ? Icons.construction_rounded
                          : Icons.architecture_rounded,
                      size: 38,
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            Text(item.nom,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(_typeLabel(item.type),
                style: TextStyle(color: colors.primary)),
            if (item.metier != null) Text(item.metier!),
            if (item.zone != null) Text(item.zone!),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
              if (item.noteMoyenne != null)
                Chip(
                    avatar: const Icon(Icons.star, size: 16),
                    label: Text(
                        '${item.noteMoyenne!.toStringAsFixed(1)} / 5 (${item.nombreAvis} avis)')),
              ...item.badges.map((badge) => Chip(
                  avatar: const Icon(Icons.verified_outlined, size: 16),
                  label: Text(_badgeLabel(badge)))),
            ]),
          ]),
        )),
        const SizedBox(height: 16),
        _Section(
            title: 'Présentation',
            child: Text(
              detail.presentation?.trim().isNotEmpty == true
                  ? detail.presentation!
                  : 'Aucune présentation renseignée pour le moment.',
            )),
        const SizedBox(height: 12),
        _Section(
            title: 'Informations professionnelles',
            child: Column(children: [
              if (detail.tarifJournalierFcfa != null)
                _InfoRow(
                    label: 'Tarif journalier',
                    value:
                        '${_formatNumber(detail.tarifJournalierFcfa!)} FCFA'),
              if (detail.effectif != null)
                _InfoRow(
                    label: 'Effectif', value: '${detail.effectif} personne(s)'),
              _InfoRow(
                  label: 'Disponibilité',
                  value: item.disponible == null
                      ? 'Non renseignée'
                      : item.disponible!
                          ? 'Disponible'
                          : 'Non disponible'),
              if (item.raisonIndisponible != null)
                _InfoRow(label: 'Information', value: item.raisonIndisponible!),
            ])),
        const SizedBox(height: 12),
        _Section(
            title: 'Réalisations',
            child: detail.vitrine.isEmpty
                ? const Text('Aucune réalisation publiée pour le moment.')
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: detail.vitrine.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.88,
                    ),
                    itemBuilder: (context, index) {
                      final value = detail.vitrine[index];
                      final realization = value is Map
                          ? Map<String, dynamic>.from(value)
                          : null;
                      if (realization == null) return const SizedBox.shrink();
                      final image = urlComplete(
                        '${realization['photoUrl'] ?? ''}',
                      );
                      final titre = '${realization['titre'] ?? 'Réalisation'}';
                      final description =
                          '${realization['description'] ?? ''}'.trim();
                      return Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: image.isEmpty
                                  ? ColoredBox(
                                      color: colors.surfaceContainerLow,
                                      child: Icon(
                                        Icons.photo_library_outlined,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    )
                                  : Image.network(
                                      image,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => ColoredBox(
                                        color: colors.surfaceContainerLow,
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    titre,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                  if (description.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  )),
        const SizedBox(height: 12),
        _Section(
            title: 'Avis clients',
            child: Text(
              detail.avis.isEmpty
                  ? 'Aucun avis pour le moment.'
                  : '${detail.avis.length} avis disponible(s).',
            )),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: item.peutRecevoirDemande
              ? () => _contact(context, ref, item.id, item.nom)
              : null,
          icon: const Icon(Icons.chat_bubble_outline_rounded),
          label: const Text('Contacter ce professionnel'),
        ),
        if (!item.peutRecevoirDemande && item.raisonIndisponible != null) ...[
          const SizedBox(height: 8),
          Text(item.raisonIndisponible!,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.error)),
        ],
      ],
    );
  }

  Future<void> _contact(
    BuildContext context,
    WidgetRef ref,
    String id,
    String nom,
  ) {
    return ouvrirConversation(
      context,
      ref,
      destinataireId: id,
      titre: nom,
    );
  }

  static String _typeLabel(String type) => switch (type) {
        'ARTISAN' => 'Artisan',
        'INGENIEUR_ARCHITECTE' => 'Architecte / Ingénieur',
        'ENTREPRISE_BTP' => 'Entreprise BTP',
        'FOURNISSEUR_MATERIAUX' => 'Fournisseur de matériaux',
        _ => type,
      };

  static String _badgeLabel(String value) =>
      value.replaceAll('_', ' ').toLowerCase();
  static String _formatNumber(int value) => value.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (match) => ' ',
      );
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            child,
          ]),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child:
                  Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
