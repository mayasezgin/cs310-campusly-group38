import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/collaboration.dart';
import '../models/collaboration_request.dart';
import '../repositories/data_exception.dart';
import '../state/collaboration_provider.dart';
import '../state/collaboration_request_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/campusly_card.dart';
import '../widgets/community_list.dart';
import '../widgets/community_tags.dart';
import 'community/collaboration_manage_screen.dart';

/// One collaboration: its title, owner, description, skills and team
/// availability, with the action for the signed-in account in a bar at the
/// bottom: Manage project for the owner, otherwise the join request.
class CollaborationDetailsScreen extends StatelessWidget {
  const CollaborationDetailsScreen({super.key, required this.collaborationId});

  final String collaborationId;

  /// The page content is at most this wide on large screens.
  static const maxContentWidth = 720.0;

  @override
  Widget build(BuildContext context) {
    final collaborations = context.watch<CollaborationProvider>();
    final project = collaborations.collaborationById(collaborationId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
      ),
      body: project == null
          ? collaborations.isLoading
                ? const Center(child: CircularProgressIndicator())
                : _Unavailable(message: collaborations.errorMessage)
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.xl,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: maxContentWidth,
                    ),
                    child: _ProjectContent(project: project),
                  ),
                ),
              ],
            ),
      // Below the page, never over it, and above the home indicator.
      bottomNavigationBar: project == null
          ? null
          : _ActionBar(child: _JoinAction(project: project)),
    );
  }
}

class _ProjectContent extends StatelessWidget {
  const _ProjectContent({required this.project});

  final Collaboration project;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(project.title, style: AppTextStyles.screenTitle(context)),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_outline,
                  size: AppIconSize.sm,
                  color: AppColors.muted,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    'By ${project.ownerName}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
            // The spots are counted under Team availability.
            CollaborationStatusPill(collaboration: project, showSpots: false),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const _SectionTitle('About'),
        const SizedBox(height: AppSpacing.sm),
        SelectableText(
          project.description,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.ink,
            height: 1.55,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const _SectionTitle('Skills needed'),
        const SizedBox(height: AppSpacing.sm),
        if (project.skills.isEmpty)
          Text(
            'No specific skills listed.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          )
        else
          SkillChips(labels: project.skills),
        const SizedBox(height: AppSpacing.xl),
        const _SectionTitle('Team availability'),
        const SizedBox(height: AppSpacing.sm),
        _TeamCapacity(project: project),
      ],
    );
  }
}

/// How many spots are filled, as text and a bar, and how many are left.
class _TeamCapacity extends StatelessWidget {
  const _TeamCapacity({required this.project});

  final Collaboration project;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filled = project.collaboratorIds.length;
    final max = project.maxCollaborators;
    final accepting = project.isOpen && !project.isFull;

    return CampuslyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$filled of $max ${max == 1 ? 'spot' : 'spots'} filled',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            value: max == 0 ? 0 : (filled / max).clamp(0.0, 1.0),
            backgroundColor: AppColors.line,
            color: AppColors.primary,
            minHeight: 8,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            semanticsLabel: 'Team capacity',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            accepting
                ? '${CollaborationStatusPill.spots(project.spotsLeft)} '
                      'available'
                : 'Not accepting new teammates.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(title, style: AppTextStyles.sectionTitle(context)),
    );
  }
}

/// A white bar fixed to the bottom of the screen, above the home indicator.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: AppBorders.hairline),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.md,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: CollaborationDetailsScreen.maxContentWidth,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The action for the signed-in account: Manage project for the owner,
/// the state of their request, or Request to join with the reason it is
/// not possible.
class _JoinAction extends StatelessWidget {
  const _JoinAction({required this.project});

  final Collaboration project;

  static const _buttonSize = Size.fromHeight(AppSizes.control);

  Future<void> _openRequestDialog(BuildContext context) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _JoinRequestDialog(project: project),
    );
    if (!context.mounted || sent != true) return;
    _showSnackBar(context, 'Your join request has been sent.');
  }

  Future<void> _withdraw(
    BuildContext context,
    CollaborationRequest request,
  ) async {
    final provider = context.read<CollaborationRequestProvider>();
    try {
      await provider.withdrawRequest(request);
      if (!context.mounted) return;
      _showSnackBar(context, 'Join request withdrawn.');
    } on DataException catch (error) {
      if (!context.mounted) return;
      _showSnackBar(context, error.message);
    }
  }

  /// Shows [message] at once, in place of an earlier one.
  static void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final requests = context.watch<CollaborationRequestProvider>();
    final uid = requests.currentUserId;

    if (project.isOwnedBy(uid)) {
      final waiting = requests
          .requestsFor(project.id)
          .where((request) => request.isPending)
          .length;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (waiting > 0) ...[
            _Status(
              icon: Icons.mark_email_unread_outlined,
              tone: AppColors.noticesTone,
              title:
                  '$waiting new ${waiting == 1 ? 'request' : 'requests'} '
                  'to review',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          FilledButton.icon(
            onPressed: () =>
                CollaborationManageScreen.open(context, project.id),
            style: FilledButton.styleFrom(minimumSize: _buttonSize),
            icon: const Icon(Icons.tune),
            label: const Text('Manage project'),
          ),
        ],
      );
    }

    if (requests.isLoading) {
      return const SizedBox(
        height: AppSizes.control,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (requests.hasError) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Status(
            icon: Icons.error_outline,
            tone: AppColors.socialTone,
            title: 'Could not check your request',
            message: requests.errorMessage ?? 'Unable to check join requests.',
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: requests.retry,
            style: OutlinedButton.styleFrom(minimumSize: _buttonSize),
            child: const Text('Try Again'),
          ),
        ],
      );
    }

    final mine = requests.sentRequestFor(project.id);
    if (mine != null) {
      return switch (mine.status) {
        CollaborationRequestStatus.pending => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Status(
              icon: Icons.schedule_outlined,
              tone: AppColors.noticesTone,
              title: 'Request pending',
              message: 'The owner has not answered yet.',
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: requests.isProcessing(mine.id)
                  ? null
                  : () => _withdraw(context, mine),
              style: OutlinedButton.styleFrom(minimumSize: _buttonSize),
              icon: const Icon(Icons.undo),
              label: const Text('Withdraw request'),
            ),
          ],
        ),
        CollaborationRequestStatus.accepted => const _Status(
          icon: Icons.check_circle_outline,
          tone: AppColors.diningTone,
          title: 'Request accepted',
          message: 'You are part of this team.',
        ),
        CollaborationRequestStatus.declined => const _Status(
          icon: Icons.cancel_outlined,
          tone: AppColors.socialTone,
          title: 'Request declined',
          message: 'The owner declined your request for this project.',
        ),
      };
    }

    if (project.hasCollaborator(uid)) {
      return const _Status(
        icon: Icons.check_circle_outline,
        tone: AppColors.diningTone,
        title: 'You are part of this team',
      );
    }

    // No request yet, or it was withdrawn.
    final blockedReason = requests.requestBlockedReason(project);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (blockedReason != null) ...[
          Text(
            blockedReason,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        FilledButton.icon(
          onPressed: blockedReason == null && !requests.isSendingTo(project.id)
              ? () => _openRequestDialog(context)
              : null,
          style: FilledButton.styleFrom(minimumSize: _buttonSize),
          icon: const Icon(Icons.send_outlined),
          label: const Text('Request to join'),
        ),
      ],
    );
  }
}

/// An icon in a tinted circle with a title and an optional message.
class _Status extends StatelessWidget {
  const _Status({
    required this.icon,
    required this.tone,
    required this.title,
    this.message,
  });

  final IconData icon;
  final CategoryTone tone;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tone.background,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(icon, size: AppIconSize.md, color: tone.foreground),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (message != null)
                  Text(
                    message!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the collaboration was removed or could not be loaded.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CommunityListMessage(
              icon: Icons.folder_off_outlined,
              title: 'Collaboration unavailable',
              description: message ?? 'This project may have been removed.',
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go back'),
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinRequestDialog extends StatefulWidget {
  const _JoinRequestDialog({required this.project});

  final Collaboration project;

  @override
  State<_JoinRequestDialog> createState() => _JoinRequestDialogState();
}

class _JoinRequestDialogState extends State<_JoinRequestDialog> {
  final _messageController = TextEditingController();

  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await context.read<CollaborationRequestProvider>().sendRequest(
        widget.project,
        message: _messageController.text.trim(),
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on DataException catch (error) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _submitting = false;
        _error = 'Unable to send the request. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Request to join'),
      // Scrolls with the keyboard open or with large text.
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.project.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Introduce yourself to the project owner '
              '(optional).',
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _messageController,
              enabled: !_submitting,
              minLines: 2,
              maxLines: 4,
              maxLength: CollaborationRequest.messageMaxLength,
              decoration: const InputDecoration(
                hintText: 'I would love to contribute because...',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Sending...' : 'Send request'),
        ),
      ],
    );
  }
}
