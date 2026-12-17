import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/json_utils.dart';
import '../models/client_project.dart';
import '../providers/client_project_provider.dart';
import '../widgets/client_widgets.dart';
import 'project_detail_screen.dart';

export 'project_detail_screen.dart' show ProjectDetailScreen;

class OpenProjectsScreen extends StatelessWidget {
  const OpenProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Projets ouverts')),
      body: const OpenProjectsView(),
    );
  }
}

/// Projets publiés sans prestataire (vitrine des professionnels).
class OpenProjectsView extends ConsumerWidget {
  const OpenProjectsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(openProjectsProvider);
    return projects.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => DataErrorView(
        message: errorMessage(error),
        onRetry: () => ref.invalidate(openProjectsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref.refresh(openProjectsProvider.future),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: const [
                EmptyBlock(
                  icon: Icons.folder_open_outlined,
                  title: 'Aucun projet ouvert pour le moment',
                  subtitle: 'Tirez vers le bas pour actualiser.',
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(openProjectsProvider.future),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, index) => OpenProjectCard(project: items[index]),
          ),
        );
      },
    );
  }
}

class OpenProjectCard extends StatelessWidget {
  const OpenProjectCard({super.key, required this.project});

  final ClientProject project;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProjectDetailScreen(projectId: project.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                project.title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                project.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 18),
                  const SizedBox(width: 4),
                  Expanded(child: Text(project.location)),
                  if (project.budgetFcfa > 0)
                    Text(
                      formatFcfa(project.budgetFcfa),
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
