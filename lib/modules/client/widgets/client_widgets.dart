import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/json_utils.dart';
import '../models/client_project.dart';

/// Couleur d'un statut du backend (projet, jalon, séquestre, devis...).
Color statusColor(String? status) {
  switch (status) {
    case 'VALIDE':
    case 'FUNDED':
    case 'COMPLETED':
    case 'CONFIRME':
    case 'ACCEPTEE':
    case 'PUBLIE':
    case 'TERMINE':
      return AppColors.successGreen;
    case 'SOUMIS':
    case 'PENDING_PAYMENT':
    case 'PARTIAL_RELEASE':
    case 'ACCEPTE_EN_ATTENTE':
    case 'PRESTATAIRE_CHOISI':
      return AppColors.warningOrange;
    case 'REJETE':
    case 'LITIGE':
    case 'DISPUTED':
    case 'REFUSEE':
    case 'RETIRE':
    case 'EXPIRE':
    case 'NON_RETENU':
      return AppColors.errorRed;
    case 'ENVOYE':
    case 'ENVOYEE':
    case 'VU':
      return AppColors.primaryBlue;
    default:
      return const Color(0xFF64748B);
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.label});

  final String? status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    final text = label ?? libelleStatut(status);
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class DataErrorView extends StatelessWidget {
  const DataErrorView(
      {super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined,
                size: 40, color: Color(0xFF64748B)),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}

class EmptyBlock extends StatelessWidget {
  const EmptyBlock({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color = AppColors.primaryBlue,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              height: 1.1,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte d'un projet du client : statut, avancement des jalons et séquestre
/// (comme les cartes du tableau de bord web).
class ProjectViewCard extends StatelessWidget {
  const ProjectViewCard({super.key, required this.view, required this.onTap});

  final ProjectView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final project = view.project;
    final escrow = view.escrow;

    // Même logique que le web : séquestre > publié > brouillon
    final String statusKey;
    if (escrow != null) {
      statusKey = escrow.status;
    } else if (project.status == 'RETIRE') {
      statusKey = 'RETIRE';
    } else {
      statusKey = project.published ? 'PUBLIE' : 'BROUILLON';
    }

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderNeutral),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      project.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(status: statusKey),
                ],
              ),
              const SizedBox(height: 6),
              if (project.type.isNotEmpty || project.location.isNotEmpty)
                Text(
                  [project.type, project.location]
                      .where((e) => e.isNotEmpty)
                      .join(' • '),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              if (project.milestones.isNotEmpty) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: project.progress,
                    minHeight: 6,
                    backgroundColor:
                        AppColors.primaryBlue.withValues(alpha: 0.10),
                    color: AppColors.successGreen,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${project.validatedCount} / ${project.milestones.length} jalons',
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (project.toValidateCount > 0) ...[
                      const SizedBox(width: 12),
                      Text(
                        '${project.toValidateCount} à valider',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warningOrange,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  if (escrow != null && escrow.providerName.isNotEmpty)
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.person_outline, size: 16),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              escrow.providerName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  Text(
                    formatFcfa(escrow?.totalFcfa ?? project.budgetFcfa),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
