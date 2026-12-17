import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routing/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/settings_screen.dart';
import '../../partner/messagerie/messagerie_screens.dart';
import '../providers/client_project_provider.dart';
import '../widgets/client_widgets.dart';
import 'client_projects_screen.dart';
import 'project_detail_screen.dart';

class ClientDashboardScreen extends ConsumerStatefulWidget {
  const ClientDashboardScreen({super.key});

  @override
  ConsumerState<ClientDashboardScreen> createState() =>
      _ClientDashboardScreenState();
}

class _ClientDashboardScreenState extends ConsumerState<ClientDashboardScreen> {
  int _currentIndex = 0;

  Future<void> _openCreateProject() async {
    final created =
        await Navigator.of(context).pushNamed(AppRoutes.createProject);
    if (created == true) {
      ref.invalidate(clientProjectsProvider);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(compteProvider);
    ref.invalidate(clientProjectsProvider);
    await ref.read(clientProjectsProvider.future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final compte = ref.watch(compteProvider).asData?.value;
    final firstName = compte?.firstName ?? '';
    final unreadNotifs = compte?.unreadNotifications ?? 0;
    final unreadMsgs = compte?.unreadMessages ?? 0;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: _currentIndex >= 2
          ? null
          : AppBar(
              backgroundColor: scheme.surface,
              elevation: 0,
              scrolledUnderElevation: 0,
              titleSpacing: 20,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    firstName.isEmpty ? 'Bonjour' : 'Bonjour, $firstName',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    'Bienvenue sur votre espace',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Rechercher un professionnel',
                  onPressed: () => Navigator.of(context)
                      .pushNamed(AppRoutes.prestataireSearch),
                  icon: const Icon(Icons.search_rounded),
                ),
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: () async {
                    await Navigator.of(context)
                        .pushNamed(AppRoutes.notifications);
                    ref.invalidate(compteProvider);
                    ref.invalidate(notificationsProvider);
                  },
                  icon: Badge(
                    isLabelVisible: unreadNotifs > 0,
                    label: Text('$unreadNotifs'),
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRoutes.profile),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: scheme.onPrimaryContainer,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHome(),
            const ClientProjectsScreen(),
            const MessagerieListePage(),
            const SettingsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 0 || index == 1) ref.invalidate(clientProjectsProvider);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Accueil',
          ),
          const NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'Projets',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadMsgs > 0,
              label: Text('$unreadMsgs'),
              child: const Icon(Icons.chat_bubble_outline_rounded),
            ),
            selectedIcon: const Icon(Icons.chat_bubble_rounded),
            label: 'Messages',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final projects = ref.watch(clientProjectsProvider);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Card(
            elevation: 0,
            color: scheme.primaryContainer,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vous avez un projet ?',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Décrivez votre besoin et recevez des devis de professionnels.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _openCreateProject,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Créer un projet'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          projects.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => SizedBox(
              height: 200,
              child: DataErrorView(
                message: errorMessage(e),
                onRetry: () => ref.invalidate(clientProjectsProvider),
              ),
            ),
            data: (items) {
              final toValidate =
                  items.fold<int>(0, (s, v) => s + v.project.toValidateCount);
              final totalMilestones =
                  items.fold<int>(0, (s, v) => s + v.project.milestones.length);
              final validated =
                  items.fold<int>(0, (s, v) => s + v.project.validatedCount);
              final secured =
                  items.fold<int>(0, (s, v) => s + (v.escrow?.totalFcfa ?? 0));

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (items.isNotEmpty) ...[
                    Text(
                      'Vue d’ensemble',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent: 124,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                      ),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        KpiTile(
                          icon: Icons.folder_copy_rounded,
                          value: '${items.length}',
                          label: 'Projets',
                        ),
                        KpiTile(
                          icon: Icons.pending_actions_rounded,
                          value: '$toValidate',
                          label: 'À valider',
                          color: AppColors.warningOrange,
                        ),
                        KpiTile(
                          icon: Icons.task_alt_rounded,
                          value: '$validated / $totalMilestones',
                          label: 'Jalons validés',
                          color: AppColors.successGreen,
                        ),
                        KpiTile(
                          icon: Icons.account_balance_wallet_rounded,
                          value: formatFcfa(secured),
                          label: 'Argent déposé',
                          color: AppColors.goldAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Mes projets',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _currentIndex = 1),
                        child: const Text('Voir tout'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    const EmptyBlock(
                      icon: Icons.folder_open_outlined,
                      title: 'Aucun projet pour le moment',
                      subtitle: 'Créez votre premier projet pour commencer.',
                    )
                  else
                    for (final view in items.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ProjectViewCard(
                          view: view,
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProjectDetailScreen(
                                    projectId: view.project.id),
                              ),
                            );
                            ref.invalidate(clientProjectsProvider);
                          },
                        ),
                      ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: ListTile(
              leading: Icon(Icons.architecture_outlined, color: scheme.primary),
              title: const Text('Propositions d’études'),
              subtitle: const Text('Architectes et ingénieurs'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.proposals),
            ),
          ),
        ],
      ),
    );
  }
}
