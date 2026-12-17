import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routing/app_router.dart';
import '../../../core/network/api_exception.dart';
import '../providers/client_project_provider.dart';
import '../widgets/client_widgets.dart';
import 'project_detail_screen.dart';

/// Onglet « Projets » du client : `GET /api/clients/projets` (comme le web).
class ClientProjectsScreen extends ConsumerWidget {
  const ClientProjectsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final created =
        await Navigator.of(context).pushNamed(AppRoutes.createProject);
    if (created == true) {
      ref.invalidate(clientProjectsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(clientProjectsProvider);
    return Scaffold(
      body: projects.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => DataErrorView(
          message: errorMessage(error),
          onRetry: () => ref.invalidate(clientProjectsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => ref.refresh(clientProjectsProvider.future),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: const [
                  EmptyBlock(
                    icon: Icons.folder_open_outlined,
                    title: 'Aucun projet pour le moment',
                    subtitle: 'Créez votre premier projet pour commencer.',
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(clientProjectsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) => ProjectViewCard(
                view: items[index],
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProjectDetailScreen(
                        projectId: items[index].project.id,
                      ),
                    ),
                  );
                  ref.invalidate(clientProjectsProvider);
                },
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: BottomAppBar(
        child: SizedBox(
          height: 56,
          child: FilledButton.icon(
            onPressed: () => _create(context, ref),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ajouter un projet'),
          ),
        ),
      ),
    );
  }
}
