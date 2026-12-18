import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/collaboration.dart';
import '../../models/collaboration_request.dart';
import '../../models/showcase.dart';
import '../../repositories/data_exception.dart';
import '../../state/collaboration_provider.dart';
import '../../state/collaboration_request_provider.dart';
import '../../state/showcase_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import 'collaboration_form_screen.dart';
import 'collaboration_manage_screen.dart';
import 'community_widgets.dart';
import 'showcase_form_screen.dart';

/// Tabs of [MyCommunityScreen].
enum MyCommunityTab { showcases, collaborations, requests }

/// The signed-in student's own Community content: their showcase projects,
/// the collaborations they posted or joined, and the join requests they
/// sent. Everything here can be created, edited or deleted.
class MyCommunityScreen extends StatelessWidget {
  const MyCommunityScreen({
    super.key,
    this.initialTab = MyCommunityTab.showcases,
  });

  final MyCommunityTab initialTab;

  /// Opens the screen with the Campusly palette.
  static Future<void> open(
    BuildContext context, {
    MyCommunityTab initialTab = MyCommunityTab.showcases,
  }) => pushCommunityScreen<void>(
    context,
    MyCommunityScreen(initialTab: initialTab),
  );

  @override
  Widget build(BuildContext context) {
    final showcases = context.watch<ShowcaseProvider>();
    final requests = context.watch<CollaborationRequestProvider>();

    return DefaultTabController(
      length: MyCommunityTab.values.length,
      initialIndex: initialTab.index,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'My Community',
            style: AppTextStyles.sectionTitle(context)?.copyWith(
              color: ClubPalette.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          bottom: TabBar(
            labelColor: ClubPalette.primary,
            indicatorColor: ClubPalette.primary,
            unselectedLabelColor: ClubPalette.muted,
            tabs: [
              const Tab(text: 'Projects'),
              Tab(
                child: Badge(
                  isLabelVisible: requests.pendingIncomingCount > 0,
                  label: Text('${requests.pendingIncomingCount}'),
                  child: const Text('Collaborations'),
                ),
              ),
              const Tab(text: 'Requests'),
            ],
          ),
        ),
        body: SafeArea(
          child: showcases.canPost
              ? const TabBarView(
                  children: [
                    _MyShowcasesTab(),
                    _MyCollaborationsTab(),
                    _SentRequestsTab(),
                  ],
                )
              : CommunityEmptyState(
                  icon: Icons.lock_outline,
                  title: 'Student account needed',
                  message: showcases.postBlockedReason ?? '',
                ),
        ),
      ),
    );
  }
}

/// Shows loading and error states the same way in every tab.
class _TabState extends StatelessWidget {
  const _TabState({
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.child,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null) {
      return Center(
        child: CommunityEmptyState(
          icon: Icons.cloud_off,
          title: 'Something went wrong',
          message: errorMessage!,
          action: TextButton(
            onPressed: onRetry,
            child: const Text('Try again'),
          ),
        ),
      );
    }
    if (isLoading) return const Center(child: CircularProgressIndicator());
    return child;
  }
}

class _MyShowcasesTab extends StatelessWidget {
  const _MyShowcasesTab();

  Future<void> _delete(BuildContext context, Showcase showcase) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete project?',
      message:
          '"${showcase.title}" will be removed from the showcase. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<ShowcaseProvider>().deleteShowcase(showcase);
      if (context.mounted) showCommunitySnackBar(context, 'Project deleted.');
    } on DataException catch (e) {
      if (context.mounted) showCommunitySnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShowcaseProvider>();
    final mine = provider.myShowcases;

    return _TabState(
      isLoading: provider.isLoading,
      errorMessage: provider.errorMessage,
      onRetry: provider.retry,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          _NewButton(
            label: 'Share a project',
            onPressed: () => ShowcaseFormScreen.open(context),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (mine.isEmpty)
            const CommunityEmptyState(
              icon: Icons.auto_awesome_outlined,
              title: 'No projects yet',
              message:
                  'Share something you built so other students can see it.',
            )
          else
            for (final showcase in mine)
              _OwnedCard(
                title: showcase.title,
                subtitle: showcase.description,
                chips: showcase.tags,
                footer: showcase.projectUrl,
                onEdit: () =>
                    ShowcaseFormScreen.open(context, showcase: showcase),
                onDelete: () => _delete(context, showcase),
              ),
        ],
      ),
    );
  }
}

class _MyCollaborationsTab extends StatelessWidget {
  const _MyCollaborationsTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollaborationProvider>();
    final requests = context.watch<CollaborationRequestProvider>();
    final mine = provider.myCollaborations;
    final joined = provider.joinedCollaborations;

    return _TabState(
      isLoading: provider.isLoading,
      errorMessage: provider.errorMessage,
      onRetry: provider.retry,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          _NewButton(
            label: 'Find teammates',
            onPressed: () => CollaborationFormScreen.open(context),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (mine.isEmpty)
            const CommunityEmptyState(
              icon: Icons.group_add_outlined,
              title: 'No collaborations yet',
              message: 'Post a project idea and the skills you need.',
            )
          else
            for (final project in mine)
              _CollaborationCard(
                project: project,
                pendingCount: requests
                    .requestsFor(project.id)
                    .where((r) => r.isPending)
                    .length,
                onTap: () =>
                    CollaborationManageScreen.open(context, project.id),
              ),
          if (joined.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Projects you joined',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final project in joined) _CollaborationCard(project: project),
          ],
        ],
      ),
    );
  }
}

class _SentRequestsTab extends StatelessWidget {
  const _SentRequestsTab();

  Future<void> _withdraw(BuildContext context, CollaborationRequest r) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Withdraw request?',
      message:
          'Your request to join "${r.collaborationTitle}" will be removed.',
      confirmLabel: 'Withdraw',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<CollaborationRequestProvider>().withdrawRequest(r);
      if (context.mounted) showCommunitySnackBar(context, 'Request withdrawn.');
    } on DataException catch (e) {
      if (context.mounted) showCommunitySnackBar(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<CollaborationRequestProvider>();
    final sent = requests.sentRequests;

    return _TabState(
      isLoading: requests.isLoading,
      errorMessage: requests.errorMessage,
      onRetry: requests.retry,
      child: sent.isEmpty
          ? const Center(
              child: CommunityEmptyState(
                icon: Icons.send_outlined,
                title: 'No requests sent',
                message:
                    'When you ask to join a collaboration, you can follow it here.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                for (final r in sent)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: ClubPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  r.collaborationTitle,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              _StatusChip(r.status),
                            ],
                          ),
                          if (r.message.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              '"${r.message.trim()}"',
                              style: AppTextStyles.caption(context),
                            ),
                          ],
                          if (r.isPending)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: requests.isProcessing(r.id)
                                    ? null
                                    : () => _withdraw(context, r),
                                child: const Text('Withdraw'),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);

  final CollaborationRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final style = requestStatusStyle(status);
    return CommunityChip(
      label: style.label,
      background: style.background,
      foreground: style.foreground,
    );
  }
}

class _NewButton extends StatelessWidget {
  const _NewButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add),
      label: Text(label),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: ClubPalette.primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}

/// A post owned by the student, with Edit and Delete buttons.
class _OwnedCard extends StatelessWidget {
  const _OwnedCard({
    required this.title,
    required this.subtitle,
    required this.chips,
    required this.onEdit,
    required this.onDelete,
    this.footer,
  });

  final String title;
  final String subtitle;
  final List<String> chips;
  final String? footer;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ClubPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
            if (chips.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              CommunityChipWrap(labels: chips),
            ],
            if (footer != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                footer!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption(context),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A collaboration with its status and teammate count. Tapping one the
/// student owns opens [CollaborationManageScreen].
class _CollaborationCard extends StatelessWidget {
  const _CollaborationCard({
    required this.project,
    this.pendingCount = 0,
    this.onTap,
  });

  final Collaboration project;
  final int pendingCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final closed = CommunityStatusColors.closed;
    final open = CommunityStatusColors.accepted;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: ClubPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        project.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    CommunityChip(
                      label: project.isOpen ? 'Open' : 'Closed',
                      background: project.isOpen
                          ? open.background
                          : closed.background,
                      foreground: project.isOpen
                          ? open.foreground
                          : closed.foreground,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                CommunityChipWrap(labels: project.skills),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    const Icon(
                      Icons.group_outlined,
                      size: 18,
                      color: ClubPalette.muted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        '${project.collaboratorIds.length}/'
                        '${project.maxCollaborators} teammates',
                        style: AppTextStyles.caption(context),
                      ),
                    ),
                    if (onTap != null)
                      const Icon(Icons.chevron_right, color: ClubPalette.muted),
                  ],
                ),
                if (pendingCount > 0) ...[
                  const SizedBox(height: AppSpacing.sm),
                  CommunityChip(
                    icon: Icons.mark_email_unread_outlined,
                    label: pendingCount == 1
                        ? '1 new request'
                        : '$pendingCount new requests',
                    background: CommunityStatusColors.pending.background,
                    foreground: CommunityStatusColors.pending.foreground,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
