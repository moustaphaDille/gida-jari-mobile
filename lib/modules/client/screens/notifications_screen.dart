import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json_utils.dart';
import '../providers/client_project_provider.dart';
import '../widgets/client_widgets.dart';

/// Notifications du compte (`GET /api/compte/notifications`), comme le web.
/// Valable pour tous les profils.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Comme le web : ouvrir la liste marque tout comme lu (après affichage).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ref.read(clientProjectServiceProvider).markNotificationsRead();
        ref.invalidate(compteProvider);
      } catch (_) {
        // non bloquant
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => DataErrorView(
          message: errorMessage(e),
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: EmptyBlock(
                icon: Icons.notifications_none_rounded,
                title: 'Aucune notification',
                subtitle:
                    'Vous serez prévenu ici de l’avancement de vos projets.',
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(notificationsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = items[i];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: n.read ? Colors.white : AppColors.primaryBlueBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderNeutral),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (n.content.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(n.content),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        timeAgo(n.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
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
