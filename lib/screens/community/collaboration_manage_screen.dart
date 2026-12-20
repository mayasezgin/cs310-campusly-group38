import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/collaboration.dart';
import '../../models/collaboration_request.dart';
import '../../repositories/data_exception.dart';
import '../../state/collaboration_provider.dart';
import '../../state/collaboration_request_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/date_labels.dart';
import '../../widgets/campusly_card.dart';
import '../../widgets/community_tags.dart';
import '../../widgets/initials_avatar.dart';
import 'collaboration_form_screen.dart';
import 'community_widgets.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/skeleton.dart';
import '../../widgets/feedback_snack_bar.dart';

/// Lets the owner of a collaboration answer join requests, edit it, close
/// or reopen it, and delete it.
///
/// Reads the collaboration by [collaborationId] on every build, so it shows
/// the latest data and closes itself if the collaboration is deleted.
class CollaborationManageScreen extends StatelessWidget {
  const CollaborationManageScreen({super.key, required this.collaborationId});

  final String collaborationId;

  /// The page is at most this wide on large screens.
  static const maxContentWidth = 720.0;

  /// Opens the screen with the Campusly palette.
  static Future<void> open(BuildContext context, String collaborationId) =>
      pushCommunityScreen<void>(
        context,
        CollaborationManageScreen(collaborationId: collaborationId),
      );

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
    String doneMessage,
  ) async {
    try {
      await action();
      if (context.mounted) {
        showFeedback(context, doneMessage, kind: FeedbackKind.success);
      }
    } on DataException catch (e) {
      if (context.mounted) {
        showFeedback(context, e.message, kind: FeedbackKind.error);
      }
    }
  }

  Future<void> _delete(BuildContext context, Collaboration project) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Delete collaboration?',
      message:
          '"${project.title}" and all of its join requests will be removed. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !context.mounted) return;
    final provider = context.read<CollaborationProvider>();
    try {
      await provider.deleteCollaboration(project);
    } on DataException catch (e) {
      if (context.mounted) {
        showFeedback(context, e.message, kind: FeedbackKind.error);
      }
      return;
    }
    if (!context.mounted) return;
    showFeedback(context, 'Collaboration deleted.', kind: FeedbackKind.success);
    Navigator.of(context).pop();
  }

  Future<void> _decline(BuildContext context, CollaborationRequest r) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Decline request?',
      message:
          '${r.requesterName} will not be able to request this project again.',
      confirmLabel: 'Decline',
      icon: Icons.person_remove_outlined,
    );
    if (!confirmed || !context.mounted) return;
    await _run(
      context,
      () => context.read<CollaborationRequestProvider>().declineRequest(r),
      'Request declined.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final collaborations = context.watch<CollaborationProvider>();
    final requests = context.watch<CollaborationRequestProvider>();
    final project = collaborations.collaborationById(collaborationId);

    if (project == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(),
        body: collaborations.isLoading
            ? const Center(child: CircularProgressIndicator())
            : const Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(AppSpacing.page),
                  child: EmptyState(
                    kind: EmptyStateKind.unavailable,
                    icon: Icons.folder_off_outlined,
                    title: 'Collaboration not found',
                    message: 'It may have been deleted.',
                  ),
                ),
              ),
      );
    }

    final canEdit = collaborations.canEdit(project);
    final all = requests.requestsFor(project.id);
    final pending = all.where((r) => r.isPending).toList();
    final accepted = all.where((r) => r.isAccepted).toList();
    final declined = all.where((r) => r.isDeclined).toList();

    final width = MediaQuery.sizeOf(context).width;
    final side = math.max(AppSpacing.page, (width - maxContentWidth) / 2);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Manage Project'),
        actions: [
          if (canEdit) ...[
            IconButton(
              tooltip: 'Edit project',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  CollaborationFormScreen.open(context, collaboration: project),
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (value) {
                switch (value) {
                  case 'toggle':
                    _run(
                      context,
                      () => collaborations.setStatus(
                        project,
                        project.isOpen
                            ? CollaborationStatus.closed
                            : CollaborationStatus.open,
                      ),
                      project.isOpen
                          ? 'Collaboration closed.'
                          : 'Collaboration reopened.',
                    );
                  case 'delete':
                    _delete(context, project);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'toggle',
                  child: ListTile(
                    leading: Icon(
                      project.isOpen ? Icons.lock_outline : Icons.lock_open,
                    ),
                    title: Text(project.isOpen ? 'Close' : 'Reopen'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline, color: AppColors.error),
                    title: Text(
                      'Delete',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            side,
            AppSpacing.sm,
            side,
            AppSpacing.xl,
          ),
          children: [
            _ProjectSummary(project: project),
            const SizedBox(height: AppSpacing.lg),
            TeamCapacityCard(collaboration: project),
            _SectionTitle('Waiting for your answer', count: pending.length),
            if (requests.hasError)
              EmptyState.error(
                title: 'Could not load requests',
                message: requests.errorMessage!,
                onRetry: requests.retry,
              )
            else if (requests.isLoading)
              SkeletonList(
                label: 'Loading join requests',
                count: 2,
                builder: (_) => const SkeletonCard(chips: false),
              )
            else if (pending.isEmpty)
              const EmptyState(
                icon: Icons.inbox_outlined,
                tone: AppColors.academicTone,
                title: 'No new requests',
                message: 'Students who want to join will show up here.',
              )
            else
              for (final (i, r) in pending.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.md),
                _PendingRequestCard(
                  request: r,
                  isProcessing: requests.isProcessing(r.id),
                  isFull: project.isFull,
                  onDecline: () => _decline(context, r),
                  onAccept: () => _run(
                    context,
                    () => requests.acceptRequest(r),
                    '${r.requesterName} joined your project.',
                  ),
                ),
              ],
            if (accepted.isNotEmpty) ...[
              _SectionTitle('Teammates', count: accepted.length),
              _AnsweredRequests(requests: accepted),
            ],
            if (declined.isNotEmpty) ...[
              _SectionTitle('Declined', count: declined.length),
              _AnsweredRequests(requests: declined),
            ],
          ],
        ),
      ),
    );
  }
}

/// The project's title, status, description and skills.
class _ProjectSummary extends StatelessWidget {
  const _ProjectSummary({required this.project});

  final Collaboration project;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(project.title, style: AppTextStyles.screenTitle(context)),
        ),
        const SizedBox(height: AppSpacing.sm),
        // The team size is in the card below.
        CollaborationStatusPill(collaboration: project, showSpots: false),
        const SizedBox(height: AppSpacing.md),
        Text(
          project.description,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.ink, height: 1.5),
        ),
        if (project.skills.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          SkillChips(labels: project.skills),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Text(
          '$title ($count)',
          style: AppTextStyles.sectionTitle(context),
        ),
      ),
    );
  }
}

/// Who sent a request and when.
class _Requester extends StatelessWidget {
  const _Requester({required this.request});

  final CollaborationRequest request;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sent = request.createdAt;
    return StatusBadgeRow(
      centered: true,
      content: Row(
        children: [
          InitialsAvatar(name: request.requesterName),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  request.requesterName,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (sent != null)
                  Text(
                    'Sent ${dayMonthLabel(sent)}',
                    style: AppTextStyles.caption(context),
                  ),
              ],
            ),
          ),
        ],
      ),
      badge: RequestStatusPill(status: request.status),
    );
  }
}

/// The applicant's message on a light background, or a note that there is
/// none.
class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final message = text.trim();
    if (message.isEmpty) {
      return Text(
        'No message.',
        style: textTheme.bodySmall?.copyWith(
          color: AppColors.muted,
          fontStyle: FontStyle.italic,
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        message,
        style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
      ),
    );
  }
}

/// A request waiting for an answer, with Decline and Accept.
class _PendingRequestCard extends StatelessWidget {
  const _PendingRequestCard({
    required this.request,
    required this.isProcessing,
    required this.isFull,
    required this.onDecline,
    required this.onAccept,
  });

  final CollaborationRequest request;
  final bool isProcessing;
  final bool isFull;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return CampuslyCard(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Requester(request: request),
          const SizedBox(height: AppSpacing.md),
          _Message(text: request.message),
          if (isFull) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Styled like the Team full status it explains.
                Icon(
                  CommunityStatus.full.icon,
                  size: AppIconSize.sm,
                  color: CommunityStatus.full.tone.foreground,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Your project is full. Raise the teammate limit to '
                    'accept more.',
                    style: AppTextStyles.caption(
                      context,
                    )?.copyWith(color: CommunityStatus.full.tone.foreground),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isProcessing ? null : onDecline,
                  icon: const Icon(Icons.close, size: AppIconSize.md),
                  label: const Text('Decline'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.control),
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.errorSoft),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: isProcessing || isFull ? null : onAccept,
                  icon: const Icon(Icons.check, size: AppIconSize.md),
                  label: const Text('Accept'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.control),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Accepted or declined requests in one card, separated by thin lines.
class _AnsweredRequests extends StatelessWidget {
  const _AnsweredRequests({required this.requests});

  final List<CollaborationRequest> requests;

  @override
  Widget build(BuildContext context) {
    return CampuslyCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, r) in requests.indexed) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.line),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md + 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Requester(request: r),
                  if (r.message.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _Message(text: r.message),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
