import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json_utils.dart';
import '../models/client_models.dart';
import '../providers/client_project_provider.dart';
import '../widgets/client_widgets.dart';
import '../../../shared/widgets/app_snackbar.dart';

/// Propositions d'études reçues des architectes / ingénieurs
/// (`GET /api/clients/propositions`), comme la page « Propositions » du web.
class ProposalsScreen extends ConsumerStatefulWidget {
  const ProposalsScreen({super.key});

  @override
  ConsumerState<ProposalsScreen> createState() => _ProposalsScreenState();
}

class _ProposalsScreenState extends ConsumerState<ProposalsScreen> {
  bool _busy = false;

  Future<void> _decide(StudyProposal p, String decision) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(clientProjectServiceProvider)
          .decideProposal(p.id, decision);
      ref.invalidate(clientProposalsProvider);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        decision == 'accepter' ? 'Proposition acceptée' : 'Proposition refusée',
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final proposals = ref.watch(clientProposalsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Propositions d’études')),
      body: proposals.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => DataErrorView(
          message: errorMessage(e),
          onRetry: () => ref.invalidate(clientProposalsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyBlock(
                icon: Icons.architecture_outlined,
                title: 'Aucune proposition pour le moment',
                subtitle:
                    'Les propositions d’études de vos projets apparaîtront ici.',
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(clientProposalsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final p = items[i];
                return Container(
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
                              p.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          StatusChip(status: p.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [p.expertName, p.projectTitle]
                            .where((e) => e.isNotEmpty)
                            .join(' • '),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      if (p.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(p.description),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        formatFcfa(p.totalFcfa),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      for (final phase in p.phases)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.flag_outlined, size: 16),
                              const SizedBox(width: 6),
                              Expanded(child: Text(phase.label)),
                              Text(
                                formatFcfa(phase.amountFcfa),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      if (p.canDecide) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed:
                                    _busy ? null : () => _decide(p, 'refuser'),
                                child: const Text('Refuser'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed:
                                    _busy ? null : () => _decide(p, 'accepter'),
                                child: const Text('Accepter'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
