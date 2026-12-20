import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/collaboration.dart';
import '../../models/collaboration_request.dart';
import '../../models/showcase.dart';
import '../../repositories/data_exception.dart';
import '../../state/collaboration_provider.dart';
import '../../state/collaboration_request_provider.dart';
import '../../state/showcase_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/campusly_card.dart';
import '../../widgets/community_tags.dart';
import '../collaboration_details_screen.dart';
import '../showcase_details_screen.dart';
import 'collaboration_form_screen.dart';
import 'collaboration_manage_screen.dart';
import 'community_widgets.dart';
import 'showcase_form_screen.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/feedback_snack_bar.dart';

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

  /// The lists are at most this wide on large screens.
  static const maxContentWidth = 720.0;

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
    final pending = requests.pendingIncomingCount;

    return DefaultTabController(
      length: MyCommunityTab.values.length,
      initialIndex: initialTab.index,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          scrolledUnderElevation: 0,
          title: const Text('My Community'),
          bottom: showcases.canPost
              ? TabBar(
                  // Scrolls instead of cutting labels off with large text.
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.primary,
                  indicatorColor: AppColors.primary,
                  unselectedLabelColor: AppColors.muted,
                  dividerColor: AppColors.line,
                  tabs: [
                    const Tab(text: 'Projects'),
                    Tab(
                      child: Badge(
                        isLabelVisible: pending > 0,
                        label: Text('$pending'),
                        backgroundColor: AppColors.brandOrange,
                        offset: const Offset(14, -6),
                        child: const Text('Collaborations'),
                      ),
                    ),
                    const Tab(text: 'Requests'),
                  ],
                )
              : null,
        ),
        body: SafeArea(
          top: false,
          child: showcases.canPost
              ? const TabBarView(
                  children: [
                    _MyShowcasesTab(),
                    _MyCollaborationsTab(),
                    _SentRequestsTab(),
                  ],
                )
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.page),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: maxContentWidth,
                      ),
                      child: EmptyState(
                        kind: EmptyStateKind.unavailable,
                        icon: Icons.lock_outline,
                        title: 'Student account needed',
                        message: showcases.postBlockedReason ?? '',
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// A tab's list: page padding, centered at a readable width, with the
/// loading and error states shared by every tab.
class _TabList extends StatelessWidget {
  const _TabList({
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.skeletonLabel,
    required this.children,
  });

  final bool isLoading;

  /// What is loading, for screen readers.
  final String skeletonLabel;
  final String? errorMessage;
  final VoidCallback onRetry;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = math.max(
      AppSpacing.page,
      (width - MyCommunityScreen.maxContentWidth) / 2,
    );
    final error = errorMessage;
    return ListView(
      padding: EdgeInsets.fromLTRB(side, AppSpacing.lg, side, AppSpacing.xl),
      children: [
        if (error != null)
          EmptyState.error(
            title: 'Something went wrong',
            message: error,
            onRetry: onRetry,
          )
        else if (isLoading)
          // The count row, then cards, in the places they will take.
          SkeletonPulse(
            label: skeletonLabel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: SkeletonLine(
                    style: Theme.of(context).textTheme.labelLarge,
                    widthFactor: 0.25,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const SkeletonCard(),
                const SizedBox(height: AppSpacing.md),
                const SkeletonCard(),
              ],
            ),
          )
        else
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            children[i],
          ],
      ],
    );
  }
}

/// A count on the left and, optionally, a create button on the right.
class _TabHeader extends StatelessWidget {
  const _TabHeader({required this.count, this.action});

  final String count;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: [
        Text(
          count,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(color: AppColors.muted),
        ),
        ?action,
      ],
    );
  }
}

/// A compact filled button with a plus, for creating a post.
class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add, size: AppIconSize.md),
      label: Text(label),
    );
  }
}

String _count(int n, String noun) => '$n ${n == 1 ? noun : '${noun}s'}';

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
      if (context.mounted) {
        showFeedback(context, 'Project deleted.', kind: FeedbackKind.success);
      }
    } on DataException catch (e) {
      if (context.mounted) {
        showFeedback(context, e.message, kind: FeedbackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ShowcaseProvider>();
    final mine = provider.myShowcases;

    return _TabList(
      isLoading: provider.isLoading,
      errorMessage: provider.errorMessage,
      onRetry: provider.retry,
      skeletonLabel: 'Loading your projects',
      children: [
        _TabHeader(
          count: _count(mine.length, 'project'),
          action: _CreateButton(
            label: 'Share Project',
            onPressed: () => ShowcaseFormScreen.open(context),
          ),
        ),
        if (mine.isEmpty)
          // Share Project, just above, adds one.
          const EmptyState(
            icon: Icons.lightbulb_outline,
            tone: AppColors.noticesTone,
            title: 'No projects yet',
            message: 'Share something you built so other students can see it.',
          )
        else
          for (final showcase in mine)
            _ProjectCard(
              project: showcase,
              onOpen: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ShowcaseDetailsScreen(showcaseId: showcase.id),
                ),
              ),
              onEdit: () =>
                  ShowcaseFormScreen.open(context, showcase: showcase),
              onDelete: () => _delete(context, showcase),
            ),
      ],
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

    return _TabList(
      isLoading: provider.isLoading,
      errorMessage: provider.errorMessage,
      onRetry: provider.retry,
      skeletonLabel: 'Loading your collaborations',
      children: [
        _TabHeader(
          count: _count(mine.length, 'idea'),
          action: _CreateButton(
            label: 'Post an Idea',
            onPressed: () => CollaborationFormScreen.open(context),
          ),
        ),
        if (mine.isEmpty)
          // Post an Idea, just above, adds one.
          const EmptyState(
            icon: Icons.group_add_outlined,
            tone: AppColors.academicTone,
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
              onTap: () => CollaborationManageScreen.open(context, project.id),
            ),
        if (joined.isNotEmpty) ...[
          const _GroupHeading('Projects you joined'),
          for (final project in joined)
            _CollaborationCard(
              project: project,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CollaborationDetailsScreen(collaborationId: project.id),
                ),
              ),
            ),
        ],
      ],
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
      icon: Icons.undo,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<CollaborationRequestProvider>().withdrawRequest(r);
      if (context.mounted) {
        showFeedback(context, 'Request withdrawn.', kind: FeedbackKind.success);
      }
    } on DataException catch (e) {
      if (context.mounted) {
        showFeedback(context, e.message, kind: FeedbackKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<CollaborationRequestProvider>();
    final sent = requests.sentRequests;

    return _TabList(
      isLoading: requests.isLoading,
      errorMessage: requests.errorMessage,
      onRetry: requests.retry,
      skeletonLabel: 'Loading your requests',
      children: [
        _TabHeader(count: _count(sent.length, 'request')),
        if (sent.isEmpty)
          const EmptyState(
            icon: Icons.send_outlined,
            tone: AppColors.transportTone,
            title: 'No requests sent',
            message:
                'When you ask to join a collaboration, you can follow it here.',
          )
        else
          for (final r in sent)
            _SentRequestCard(
              request: r,
              onOpen: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CollaborationDetailsScreen(
                    collaborationId: r.collaborationId,
                  ),
                ),
              ),
              onWithdraw: r.isPending && !requests.isProcessing(r.id)
                  ? () => _withdraw(context, r)
                  : null,
            ),
      ],
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

TextStyle? _titleStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .titleSmall
    ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700);

TextStyle? _previewStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted);

/// One of the student's projects: image, title, preview and skills, with
/// Edit and Delete.
class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final Showcase project;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return CampuslyCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: 64,
                child: ProjectImage(
                  project: project,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _titleStyle(context),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      project.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _previewStyle(context),
                    ),
                    if (project.tags.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      SkillChips(labels: project.tags, maxShown: 3),
                    ],
                  ],
                ),
              ),
            ],
          ),
          _CardActions(onEdit: onEdit, onDelete: onDelete),
        ],
      ),
    );
  }
}

/// Edit and Delete at the bottom of a card.
class _CardActions extends StatelessWidget {
  const _CardActions({required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      children: [
        TextButton.icon(
          onPressed: onEdit,
          icon: const Icon(Icons.edit_outlined, size: AppIconSize.sm),
          label: const Text('Edit'),
        ),
        TextButton.icon(
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, size: AppIconSize.sm),
          label: const Text('Delete'),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
        ),
      ],
    );
  }
}

/// A collaboration with its status, skills and team size, and the number of
/// requests waiting for its owner.
class _CollaborationCard extends StatelessWidget {
  const _CollaborationCard({
    required this.project,
    required this.onTap,
    this.pendingCount = 0,
  });

  final Collaboration project;
  final int pendingCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final filled = project.collaboratorIds.length;
    return CampuslyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadgeRow(
            content: Text(
              project.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _titleStyle(context),
            ),
            // The team size is written below.
            badge: CollaborationStatusPill(
              collaboration: project,
              showSpots: false,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            project.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _previewStyle(context),
          ),
          if (project.skills.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SkillChips(labels: project.skills, maxShown: 3),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Icon(
                Icons.group_outlined,
                size: AppIconSize.xs,
                color: AppColors.muted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$filled of ${project.maxCollaborators} '
                      '${project.maxCollaborators == 1 ? 'teammate' : 'teammates'}',
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: AppColors.muted),
                    ),
                    if (pendingCount > 0)
                      CommunityStatusBadge(
                        status: CommunityStatus.pending,
                        label: _count(pendingCount, 'new request'),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ],
      ),
    );
  }
}

/// A join request the student sent: the project, its status, the message,
/// and Withdraw while it is pending.
class _SentRequestCard extends StatelessWidget {
  const _SentRequestCard({
    required this.request,
    required this.onOpen,
    required this.onWithdraw,
  });

  final CollaborationRequest request;
  final VoidCallback onOpen;

  /// Null hides the button, or disables it while the request is pending.
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    final message = request.message.trim();
    return CampuslyCard(
      onTap: onOpen,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md + 2,
        AppSpacing.md + 2,
        AppSpacing.md + 2,
        request.isPending ? AppSpacing.xs : AppSpacing.md + 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StatusBadgeRow(
            content: Text(
              request.collaborationTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _titleStyle(context),
            ),
            badge: RequestStatusPill(status: request.status),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '"$message"',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _previewStyle(context),
            ),
          ],
          if (request.isPending)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onWithdraw,
                icon: const Icon(Icons.undo, size: AppIconSize.sm),
                label: const Text('Withdraw'),
              ),
            ),
        ],
      ),
    );
  }
}
