import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json_utils.dart';
import '../../../shared/widgets/partner_actions.dart';
import '../../../features/partner/providers/partner_providers.dart';
import '../models/client_models.dart';
import '../models/client_project.dart';
import '../providers/client_project_provider.dart';
import '../widgets/client_widgets.dart';
import '../../../shared/widgets/app_snackbar.dart';

/// Détail d'un projet : infos, séquestre, jalons, devis reçus et actions.
/// Même contenu que la page « Détail du projet » du web.
class ProjectDetailScreen extends ConsumerStatefulWidget {
  const ProjectDetailScreen({required this.projectId, super.key});

  final String projectId;

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen> {
  bool _busy = false;

  void _toast(String message) {
    if (!context.mounted) return;
    AppSnackbar.success(context, message);
  }

  void _refreshAll() {
    ref.invalidate(projectDetailsProvider(widget.projectId));
    ref.invalidate(projectQuotesProvider(widget.projectId));
    ref.invalidate(clientProjectsProvider);
    ref.invalidate(compteProvider);
  }

  /// Exécute une action réseau avec indicateur + message d'erreur propre.
  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      _refreshAll();
      if (success != null) _toast(success);
    } catch (e) {
      if (mounted) AppSnackbar.error(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<String?> _askReason() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Motif du rejet'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Expliquez pourquoi cette étape est rejetée',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );
    controller.dispose();
    return (result == null || result.isEmpty) ? null : result;
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(projectDetailsProvider(widget.projectId));
    final compte = ref.watch(compteProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Détail du projet')),
      body: details.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => DataErrorView(
          message: errorMessage(error),
          onRetry: () =>
              ref.invalidate(projectDetailsProvider(widget.projectId)),
        ),
        data: (view) {
          final project = view.project;
          final isClientProfile = compte?.profileType == 'CLIENT_PARTICULIER';
          final isExpert =
              !isClientProfile && compte?.profileType == 'INGENIEUR_ARCHITECTE';
          final isOwner = isClientProfile &&
              (project.clientId == null || project.clientId == compte?.id);

          return RefreshIndicator(
            onRefresh: () async {
              _refreshAll();
              await ref.read(projectDetailsProvider(widget.projectId).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        project.title,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusChip(
                      status: view.escrow?.status ??
                          project.status ??
                          (project.published ? 'PUBLIE' : 'BROUILLON'),
                    ),
                  ],
                ),
                if (project.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(project.description),
                ],
                const SizedBox(height: 16),
                _InfoRow(
                  icon: Icons.category_outlined,
                  label: 'Type',
                  value: project.type,
                ),
                _InfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'Localisation',
                  value: project.location,
                ),
                _InfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Budget estimé',
                  value: project.budgetFcfa > 0
                      ? formatFcfa(project.budgetFcfa)
                      : '',
                ),
                _InfoRow(
                  icon: Icons.schedule_outlined,
                  label: 'Délai souhaité',
                  value: project.delaiSouhaite ?? '',
                ),
                if (!isOwner)
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Client',
                    value: project.clientName ?? '',
                  ),
                if (view.escrow != null) ...[
                  const SizedBox(height: 16),
                  _EscrowCard(
                    escrow: view.escrow!,
                    onWrite: view.escrow!.providerId == null || !isOwner
                        ? null
                        : () => ouvrirConversation(
                              context,
                              ref,
                              destinataireId: view.escrow!.providerId!,
                              titre: view.escrow!.providerName,
                              projetId: project.id,
                            ),
                  ),
                ],
                if (project.milestones.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Jalons',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  for (final m in project.milestones)
                    _MilestoneTile(
                      milestone: m,
                      canDecide: isOwner && m.needsValidation,
                      busy: _busy,
                      onValidate: () async {
                        if (await _confirm(
                          'Valider cette étape ?',
                          'Le montant de « ${m.label} » sera libéré au prestataire.',
                        )) {
                          await _run(
                            () => ref
                                .read(clientProjectServiceProvider)
                                .validateMilestone(m.id),
                            success: 'Étape validée',
                          );
                        }
                      },
                      onReject: () async {
                        final reason = await _askReason();
                        if (reason == null) return;
                        await _run(
                          () => ref
                              .read(clientProjectServiceProvider)
                              .rejectMilestone(m.id, reason),
                          success: 'Étape rejetée',
                        );
                      },
                    ),
                ],
                if (isExpert &&
                    project.published &&
                    view.escrow == null &&
                    project.status != 'RETIRE') ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          _busy ? null : () => _showProposalSheet(project),
                      icon: const Icon(Icons.architecture_outlined),
                      label: const Text('Soumettre une proposition d’étude'),
                    ),
                  ),
                ],
                if (isOwner) ..._ownerSections(project, view.escrow),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showProposalSheet(ClientProject project) async {
    final titre = TextEditingController(text: 'Étude pour ${project.title}');
    final description = TextEditingController();
    final delai = TextEditingController();
    final phaseLibelle = TextEditingController();
    final phaseDescription = TextEditingController();
    final phaseMontant = TextEditingController();
    final phaseDuree = TextEditingController();

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        var submitting = false;
        return StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Soumettre une proposition',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titre,
                    decoration: const InputDecoration(
                      labelText: 'Titre',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: description,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: delai,
                    decoration: const InputDecoration(
                      labelText: 'Délai (ex. 30 jours)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Phase principale',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phaseLibelle,
                    decoration: const InputDecoration(
                      labelText: 'Libellé de la phase',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phaseDescription,
                    decoration: const InputDecoration(
                      labelText: 'Description de la phase',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: phaseMontant,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Montant (FCFA)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: phaseDuree,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Durée (jours)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: submitting
                          ? null
                          : () async {
                              final titreValue = titre.text.trim();
                              final phaseValue = phaseLibelle.text.trim();
                              final montant =
                                  int.tryParse(phaseMontant.text.trim()) ?? 0;
                              if (titreValue.isEmpty ||
                                  phaseValue.isEmpty ||
                                  montant <= 0) {
                                AppSnackbar.warning(
                                  context,
                                  'Titre, libellé de la phase et montant sont obligatoires.',
                                );
                                return;
                              }

                              setSheetState(() => submitting = true);
                              try {
                                final duree =
                                    int.tryParse(phaseDuree.text.trim());
                                await ref
                                    .read(professionalServiceProvider)
                                    .soumettreProposition(
                                  projetId: project.id,
                                  titre: titreValue,
                                  description: description.text.trim().isEmpty
                                      ? null
                                      : description.text.trim(),
                                  delai: delai.text.trim().isEmpty
                                      ? null
                                      : delai.text.trim(),
                                  phases: [
                                    {
                                      'libelle': phaseValue,
                                      if (phaseDescription.text
                                          .trim()
                                          .isNotEmpty)
                                        'description':
                                            phaseDescription.text.trim(),
                                      'montantFcfa': montant,
                                      if (duree != null && duree > 0)
                                        'dureeJours': duree,
                                    },
                                  ],
                                );
                                if (!context.mounted) return;
                                AppSnackbar.success(
                                  context,
                                  'Proposition d’étude envoyée avec succès.',
                                );
                                _refreshAll();
                                if (sheetContext.mounted) {
                                  Navigator.of(sheetContext).pop(true);
                                }
                              } catch (e) {
                                if (sheetContext.mounted) {
                                  setSheetState(() => submitting = false);
                                }
                                if (!mounted) return;
                                AppSnackbar.error(
                                  context,
                                  errorMessage(e),
                                );
                              }
                            },
                      child: Text(submitting ? 'Envoi…' : 'Envoyer'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    titre.dispose();
    description.dispose();
    delai.dispose();
    phaseLibelle.dispose();
    phaseDescription.dispose();
    phaseMontant.dispose();
    phaseDuree.dispose();

    if (submitted == true) {
      ref.invalidate(openProjectsProvider);
    }
  }

  List<Widget> _ownerSections(ClientProject project, ProjectEscrow? escrow) {
    final service = ref.read(clientProjectServiceProvider);
    final widgets = <Widget>[const SizedBox(height: 20)];

    final isDraft = !project.published && project.status != 'RETIRE';
    if (isDraft) {
      widgets.add(
        FilledButton.icon(
          onPressed: _busy
              ? null
              : () => _run(
                    () => service.publishProject(project.id),
                    success: 'Projet publié',
                  ),
          icon: const Icon(Icons.public_rounded),
          label: const Text('Publier le projet'),
        ),
      );
    }

    final canWithdraw =
        project.published && escrow == null && project.status != 'RETIRE';
    if (canWithdraw) {
      widgets.add(
        OutlinedButton.icon(
          onPressed: _busy
              ? null
              : () async {
                  if (await _confirm(
                    'Retirer le projet ?',
                    'Il ne sera plus visible par les professionnels.',
                  )) {
                    await _run(
                      () => service.withdrawProject(project.id),
                      success: 'Projet retiré',
                    );
                  }
                },
          icon: const Icon(Icons.visibility_off_outlined),
          label: const Text('Retirer le projet'),
        ),
      );
    }

    // Devis reçus : seulement tant qu'aucun prestataire n'est engagé
    if (project.published && escrow == null) {
      widgets.add(const SizedBox(height: 20));
      widgets.add(
        Text(
          'Devis reçus',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      widgets.add(const SizedBox(height: 8));
      widgets.add(_QuotesSection(
        projectId: project.id,
        busy: _busy,
        onAccept: (q) async {
          if (await _confirm(
            'Accepter ce devis ?',
            '${q.providerName} sera prévenu et devra confirmer. '
                'Total : ${formatFcfa(q.totalFcfa)}.',
          )) {
            await _run(
              () => service.acceptQuote(q.id),
              success:
                  'Devis accepté — en attente de confirmation du prestataire',
            );
          }
        },
        onRefuse: (q) async {
          if (await _confirm(
              'Refuser ce devis ?', 'Cette action est définitive.')) {
            await _run(() => service.refuseQuote(q.id),
                success: 'Devis refusé');
          }
        },
        onWrite: (q) {
          final id = q.providerId;
          if (id == null) return;
          ouvrirConversation(
            context,
            ref,
            destinataireId: id,
            titre: q.providerName,
            projetId: project.id,
          );
        },
      ));
    }

    widgets.add(const SizedBox(height: 24));
    return widgets;
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                Text(value,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EscrowCard extends StatelessWidget {
  const _EscrowCard({required this.escrow, this.onWrite});

  final ProjectEscrow escrow;
  final VoidCallback? onWrite;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_outline_rounded,
                  color: AppColors.primaryBlue),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Argent en séquestre',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              StatusChip(status: escrow.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            formatFcfa(escrow.totalFcfa),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            '${formatFcfa(escrow.releasedFcfa)} déjà libérés',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          if (escrow.providerName.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text('Prestataire : ${escrow.providerName}')),
                if (onWrite != null)
                  TextButton.icon(
                    onPressed: onWrite,
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Écrire'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  const _MilestoneTile({
    required this.milestone,
    required this.canDecide,
    required this.busy,
    required this.onValidate,
    required this.onReject,
  });

  final ProjectMilestone milestone;
  final bool canDecide;
  final bool busy;
  final VoidCallback onValidate;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderNeutral),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  milestone.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(status: milestone.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            formatFcfa(milestone.amountFcfa),
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          if ((milestone.clientComment ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Votre commentaire : ${milestone.clientComment}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
          if (canDecide) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onValidate,
                    child: const Text('Valider'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onReject,
                    child: const Text('Rejeter'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuotesSection extends ConsumerWidget {
  const _QuotesSection({
    required this.projectId,
    required this.busy,
    required this.onAccept,
    required this.onRefuse,
    required this.onWrite,
  });

  final String projectId;
  final bool busy;
  final void Function(QuoteView) onAccept;
  final void Function(QuoteView) onRefuse;
  final void Function(QuoteView) onWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(projectQuotesProvider(projectId));
    return quotes.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => DataErrorView(
        message: errorMessage(e),
        onRetry: () => ref.invalidate(projectQuotesProvider(projectId)),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const EmptyBlock(
            icon: Icons.request_quote_outlined,
            title: 'Aucun devis reçu pour le moment',
            subtitle:
                'Les professionnels intéressés vous enverront leur devis ici.',
          );
        }
        return Column(
          children: [
            for (final q in items)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderNeutral),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            q.providerName.isEmpty
                                ? 'Prestataire'
                                : q.providerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        StatusChip(status: q.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      q.ratingCount > 0 && q.rating != null
                          ? '★ ${q.rating!.toStringAsFixed(1)} (${q.ratingCount} avis)'
                          : 'Nouveau sur Gida Jari',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatFcfa(q.totalFcfa),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if ((q.delay ?? '').isNotEmpty) Text('Délai : ${q.delay}'),
                    if ((q.message ?? '').isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(q.message!),
                    ],
                    if (q.steps.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      for (final s in q.steps)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              const Icon(Icons.flag_outlined, size: 16),
                              const SizedBox(width: 6),
                              Expanded(child: Text(s.label)),
                              Text(
                                formatFcfa(s.amountFcfa),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (q.providerId != null)
                          IconButton(
                            tooltip: 'Écrire',
                            onPressed: () => onWrite(q),
                            icon: const Icon(Icons.chat_bubble_outline),
                          ),
                        const Spacer(),
                        if (q.canDecide) ...[
                          OutlinedButton(
                            onPressed: busy ? null : () => onRefuse(q),
                            child: const Text('Refuser'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: busy ? null : () => onAccept(q),
                            child: const Text('Accepter'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
