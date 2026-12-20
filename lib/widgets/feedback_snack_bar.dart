import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// What a feedback message reports. Each kind has its own color and icon,
/// all with white text at a contrast of at least 4.5:1.
enum FeedbackKind {
  /// Something was saved, sent or removed.
  success(Icons.check_circle_outline, AppColors.onSuccess, null),

  /// Something failed.
  error(Icons.error_outline, AppColors.error, 'Error'),

  /// The student needs to do something first, such as fix a field.
  warning(Icons.warning_amber_rounded, AppColors.onNotices, 'Warning'),

  /// Neutral news, such as being logged out.
  info(Icons.info_outline, AppColors.primary, null);

  const FeedbackKind(this.icon, this.background, this.semanticLabel);

  final IconData icon;
  final Color background;

  /// Read before the message, so screen reader users hear what kind it is.
  final String? semanticLabel;

  /// The action label color: the Campusly lime on the dark green, white on
  /// the other colors, where lime would be too faint on amber.
  Color get actionColor => this == info ? AppColors.accent : AppColors.surface;
}

/// The Campusly feedback message: a floating bar with an icon and short
/// text, colored by [kind], with an optional action such as Log in.
///
/// Float it with [showFeedback] or [FeedbackMessenger.showFeedback]. It
/// shows above the bottom navigation, bottom buttons and the keyboard.
SnackBar feedbackSnackBar(
  String message, {
  FeedbackKind kind = FeedbackKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final hasAction = actionLabel != null && onAction != null;
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: kind.background,
    elevation: 2,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
    ),
    margin: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      0,
      AppSpacing.lg,
      AppSpacing.md,
    ),
    padding: EdgeInsetsDirectional.fromSTEB(
      AppSpacing.lg,
      AppSpacing.md,
      hasAction ? AppSpacing.sm : AppSpacing.lg,
      AppSpacing.md,
    ),
    content: _FeedbackContent(message: message, kind: kind),
    action: hasAction
        ? SnackBarAction(
            label: actionLabel,
            textColor: kind.actionColor,
            onPressed: onAction,
          )
        : null,
  );
}

class _FeedbackContent extends StatelessWidget {
  const _FeedbackContent({required this.message, required this.kind});

  final String message;
  final FeedbackKind kind;

  @override
  Widget build(BuildContext context) {
    final label = kind.semanticLabel;
    return Row(
      children: [
        Icon(
          kind.icon,
          color: AppColors.surface,
          size: AppIconSize.md,
          semanticLabel: label,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// The message each messenger shows now, so the same one is not shown
/// twice in a row.
final _showing = Expando<String>('feedback');

/// Shows feedback on a [ScaffoldMessengerState] taken before an `await`.
extension FeedbackMessenger on ScaffoldMessengerState {
  /// Shows [message] at once, in place of any message showing or waiting,
  /// so messages never queue up. The same message already showing is left
  /// as it is rather than shown again.
  void showFeedback(
    String message, {
    FeedbackKind kind = FeedbackKind.info,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final key = '${kind.name}\u0000$message\u0000${actionLabel ?? ''}';
    if (_showing[this] == key) return;
    clearSnackBars();
    _showing[this] = key;
    showSnackBar(
      feedbackSnackBar(
        message,
        kind: kind,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    ).closed.then((_) {
      if (_showing[this] == key) _showing[this] = null;
    });
  }
}

/// Shows [message] as Campusly feedback. See
/// [FeedbackMessenger.showFeedback].
void showFeedback(
  BuildContext context,
  String message, {
  FeedbackKind kind = FeedbackKind.info,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context).showFeedback(
    message,
    kind: kind,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}
