import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/collaboration.dart';
import '../repositories/data_exception.dart';
import '../state/collaboration_provider.dart';
import '../state/collaboration_request_provider.dart';
import '../theme/app_colors.dart';

class CollaborationDetailsScreen extends StatelessWidget {
  const CollaborationDetailsScreen({super.key, required this.collaborationId});

  final String collaborationId;

  static const green = Color(0xFF153F34);
  static const cream = AppColors.background;
  static const muted = Color(0xFF638073);
  static const blue = Color(0xFF365C9B);
  static const lightBlue = Color(0xFFDFEAFC);

  Future<void> _openRequestDialog(
    BuildContext context,
    Collaboration project,
  ) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _JoinRequestDialog(project: project),
    );

    if (!context.mounted || sent != true) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your join request has been sent.')),
    );
  }

  Future<void> _withdrawRequest(BuildContext context, String requestId) async {
    final provider = context.read<CollaborationRequestProvider>();

    final request = provider.sentRequests
        .where((item) => item.id == requestId)
        .firstOrNull;

    if (request == null) return;

    try {
      await provider.withdrawRequest(request);

      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Join request withdrawn.')));
    } on DataException catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final collaborations = context.watch<CollaborationProvider>();
    final requests = context.watch<CollaborationRequestProvider>();
    final project = collaborations.collaborationById(collaborationId);

    if (project == null) {
      return Scaffold(
        backgroundColor: cream,
        appBar: AppBar(title: const Text('Collaboration Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (collaborations.isLoading)
                  const CircularProgressIndicator()
                else ...[
                  const Icon(Icons.folder_off_outlined, size: 48, color: green),
                  const SizedBox(height: 14),
                  const Text(
                    'Collaboration unavailable',
                    style: TextStyle(
                      color: green,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    collaborations.errorMessage ??
                        'This project may have been removed.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Go back'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final acceptingMembers = project.isOpen && !project.isFull;
    final mine = requests.sentRequestFor(project.id);
    final blockedReason = requests.requestBlockedReason(project);

    final statusText = !project.isOpen
        ? 'Closed'
        : project.isFull
        ? 'Team full'
        : '${project.spotsLeft} spots available';

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('Collaboration Details'),
        backgroundColor: cream,
        foregroundColor: green,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // PROJECT HEADER
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: lightBlue,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.groups_outlined, color: blue),
                            SizedBox(width: 10),
                            Text(
                              'TEAM OPPORTUNITY',
                              style: TextStyle(
                                color: blue,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text(
                          project.title,
                          style: const TextStyle(
                            color: green,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Posted by ${project.ownerName}',
                          style: const TextStyle(
                            color: blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Chip(
                          label: Text(statusText),
                          backgroundColor: acceptingMembers
                              ? const Color(0xFFDCEEE0)
                              : const Color(0xFFECECEC),
                          side: BorderSide.none,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // DESCRIPTION
                  _DetailPanel(
                    title: 'About this project',
                    child: SelectableText(
                      project.description,
                      style: const TextStyle(
                        color: muted,
                        height: 1.7,
                        fontSize: 14,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // REQUIRED SKILLS
                  _DetailPanel(
                    title: 'Skills needed',
                    child: project.skills.isEmpty
                        ? const Text(
                            'No specific skills listed.',
                            style: TextStyle(color: muted),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final skill in project.skills)
                                Chip(
                                  label: Text(skill),
                                  backgroundColor: const Color(0xFFDFEAFC),
                                  side: BorderSide.none,
                                  labelStyle: const TextStyle(color: blue),
                                ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 16),

                  // TEAM CAPACITY
                  _DetailPanel(
                    title: 'Team availability',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${project.collaboratorIds.length} of '
                          '${project.maxCollaborators} spots filled',
                          style: const TextStyle(
                            color: green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: project.maxCollaborators == 0
                              ? 0
                              : (project.collaboratorIds.length /
                                        project.maxCollaborators)
                                    .clamp(0.0, 1.0),
                          backgroundColor: const Color(0xFFE5EBDD),
                          color: green,
                          minHeight: 9,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          acceptingMembers
                              ? '${project.spotsLeft} places remaining'
                              : 'Not accepting new teammates.',
                          style: const TextStyle(color: muted),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // REQUEST STATUS AND ACTIONS
                  _DetailPanel(
                    title: 'Join this project',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (requests.isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (requests.hasError) ...[
                          Text(
                            requests.errorMessage ??
                                'Unable to check join requests.',
                            style: const TextStyle(color: muted),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: requests.retry,
                            child: const Text('Try Again'),
                          ),
                        ] else if (mine != null) ...[
                          Row(
                            children: [
                              Icon(
                                mine.isAccepted
                                    ? Icons.check_circle_outline
                                    : mine.isDeclined
                                    ? Icons.cancel_outlined
                                    : Icons.schedule_outlined,
                                color: green,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  mine.isAccepted
                                      ? 'Request accepted'
                                      : mine.isDeclined
                                      ? 'Request declined'
                                      : 'Request pending',
                                  style: const TextStyle(
                                    color: green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (mine.isPending) ...[
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: requests.isProcessing(mine.id)
                                  ? null
                                  : () => _withdrawRequest(context, mine.id),
                              icon: const Icon(Icons.undo),
                              label: const Text('Withdraw request'),
                            ),
                          ],
                        ] else ...[
                          FilledButton.icon(
                            onPressed:
                                blockedReason == null &&
                                    !requests.isSendingTo(project.id)
                                ? () => _openRequestDialog(context, project)
                                : null,
                            icon: const Icon(Icons.send_outlined),
                            label: const Text('Request to join'),
                            style: FilledButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.all(16),
                            ),
                          ),
                          if (blockedReason != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              blockedReason,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ],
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

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF153F34),
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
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
            const SizedBox(height: 12),
            const Text(
              'Introduce yourself to the project owner '
              '(optional).',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageController,
              enabled: !_submitting,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'I would love to contribute because...',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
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
