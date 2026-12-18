import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/collaboration.dart';
import '../../models/collaboration_request.dart';
import '../../repositories/data_exception.dart';
import '../../state/collaboration_provider.dart';
import '../../state/collaboration_request_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import 'collaboration_form_screen.dart';
import 'community_widgets.dart';

/// Lets the owner of a collaboration answer join requests, edit it, close
/// or reopen it, and delete it.
///
/// Reads the collaboration by [collaborationId] on every build, so it shows
/// the latest data and closes itself if the collaboration is deleted.
class CollaborationManageScreen extends StatelessWidget {
  const CollaborationManageScreen({super.key, required this.collaborationId});

  final String collaborationId;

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
      if (context.mounted) showCommunitySnackBar(context, doneMessage);
    } on DataException catch (e) {
      if (context.mounted) showCommunitySnackBar(context, e.message);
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
      if (context.mounted) showCommunitySnackBar(context, e.message);
      return;
    }
    if (!context.mounted) return;
    showCommunitySnackBar(context, 'Collaboration deleted.');
    Navigator.of(context).pop();
  }

  Future<void> _decline(BuildContext context, CollaborationRequest r) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Decline request?',
      message:
          '${r.requesterName} will not be able to request this project again.',
      confirmLabel: 'Decline',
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
        appBar: AppBar(),
        body: collaborations.isLoading
            ? const Center(child: CircularProgressIndicator())
            : const CommunityEmptyState(
                icon: Icons.search_off,
                title: 'Collaboration not found',
                message: 'It may have been deleted.',
              ),
      );
    }

    final canEdit = collaborations.canEdit(project);
    final all = requests.requestsFor(project.id);
    final pending = all.where((r) => r.isPending).toList();
    final accepted = all.where((r) => r.isAccepted).toList();
    final declined = all.where((r) => r.isDeclined).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Manage Project',
          style: AppTextStyles.sectionTitle(
            context,
          )?.copyWith(color: ClubPalette.primary, fontWeight: FontWeight.w700),
        ),
        actions: [
          if (canEdit)
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (value) {
                switch (value) {
                  case 'edit':
                    CollaborationFormScreen.open(
                      context,
                      collaboration: project,
                    );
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
                const PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit'),
                  ),
                ),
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
                    leading: Icon(Icons.delete_outline),
                    title: Text('Delete'),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            ClubHero(
              eyebrow: project.isOpen ? 'Open for requests' : 'Closed',
              title: project.title,
              subtitle:
                  '${project.collaboratorIds.length} of '
                  '${project.maxCollaborators} teammates joined',
            ),
            const SizedBox(height: AppSpacing.lg),
            ClubPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(project.description),
                  const SizedBox(height: AppSpacing.md),
                  CommunityChipWrap(labels: project.skills),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _SectionTitle('Waiting for your answer', count: pending.length),
            if (requests.hasError)
              CommunityEmptyState(
                icon: Icons.cloud_off,
                title: 'Could not load requests',
                message: requests.errorMessage!,
                action: TextButton(
                  onPressed: requests.retry,
                  child: const Text('Try again'),
                ),
              )
            else if (requests.isLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (pending.isEmpty)
              const CommunityEmptyState(
                icon: Icons.inbox_outlined,
                title: 'No new requests',
                message: 'Students who want to join will show up here.',
              )
            else
              for (final r in pending)
                _RequestCard(
                  request: r,
                  actions: [
                    OutlinedButton(
                      onPressed: requests.isProcessing(r.id)
                          ? null
                          : () => _decline(context, r),
                      child: const Text('Decline'),
                    ),
                    FilledButton(
                      onPressed: requests.isProcessing(r.id) || project.isFull
                          ? null
                          : () => _run(
                              context,
                              () => requests.acceptRequest(r),
                              '${r.requesterName} joined your project.',
                            ),
                      child: const Text('Accept'),
                    ),
                  ],
                  note: project.isFull
                      ? 'Your project is full. Raise the teammate limit to accept more.'
                      : null,
                ),
            if (accepted.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle('Teammates', count: accepted.length),
              for (final r in accepted) _RequestCard(request: r),
            ],
            if (declined.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              _SectionTitle('Declined', count: declined.length),
              for (final r in declined) _RequestCard(request: r),
            ],
          ],
        ),
      ),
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
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        '$title ($count)',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          color: ClubPalette.ink,
        ),
      ),
    );
  }
}

/// One join request: who sent it, their message and its status.
class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, this.actions, this.note});

  final CollaborationRequest request;
  final List<Widget>? actions;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final status = requestStatusStyle(request.status);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ClubPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: ClubPalette.mint,
                  foregroundColor: ClubPalette.primary,
                  child: Text(
                    request.requesterName.isEmpty
                        ? '?'
                        : request.requesterName[0].toUpperCase(),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    request.requesterName,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                CommunityChip(
                  label: status.label,
                  background: status.background,
                  foreground: status.foreground,
                ),
              ],
            ),
            if (request.message.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('"${request.message.trim()}"'),
            ],
            if (note != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(note!, style: AppTextStyles.caption(context)),
            ],
            if (actions != null) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  for (final (i, action) in actions!.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    // The theme makes buttons full width, so each one
                    // takes an equal share of the row.
                    Expanded(child: action),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Label and colors for a request status.
({String label, Color background, Color foreground}) requestStatusStyle(
  CollaborationRequestStatus status,
) => switch (status) {
  CollaborationRequestStatus.pending => (
    label: 'Pending',
    background: CommunityStatusColors.pending.background,
    foreground: CommunityStatusColors.pending.foreground,
  ),
  CollaborationRequestStatus.accepted => (
    label: 'Accepted',
    background: CommunityStatusColors.accepted.background,
    foreground: CommunityStatusColors.accepted.foreground,
  ),
  CollaborationRequestStatus.declined => (
    label: 'Declined',
    background: CommunityStatusColors.declined.background,
    foreground: CommunityStatusColors.declined.foreground,
  ),
};
