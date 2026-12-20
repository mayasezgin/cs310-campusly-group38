import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// The Campusly dialog: a tinted icon, a centered title and message, and
/// full-width buttons under them.
///
/// The title and message scroll when they do not fit, such as with very
/// large text on a small phone, and the buttons always stay in view.
class CampuslyDialog extends StatelessWidget {
  const CampuslyDialog({
    super.key,
    required this.title,
    required this.icon,
    required this.actions,
    this.message,
    this.content,
    this.tone = AppColors.accentTone,
  });

  final String title;
  final IconData icon;

  /// The soft background and color of the icon.
  final CategoryTone tone;

  /// A sentence or two under the title.
  final String? message;

  /// More content under the message, such as a text field.
  final Widget? content;

  /// The buttons, usually a [DialogActions].
  final Widget actions;

  /// The dialog is never wider than this, on tablets.
  static const maxWidth = 400.0;

  /// Space between the dialog and the screen edges.
  static const insetPadding = EdgeInsets.symmetric(
    horizontal: AppSpacing.page,
    vertical: AppSpacing.xl,
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final message = this.message;
    final content = this.content;

    return Dialog(
      insetPadding: insetPadding,
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: ExcludeSemantics(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: tone.background,
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            child: Icon(
                              icon,
                              color: tone.foreground,
                              size: AppIconSize.lg + 4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Semantics(
                        header: true,
                        namesRoute: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (message != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                      if (content != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        content,
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: actions,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cancel and a confirming button, side by side when both labels fit on
/// one line, otherwise one above the other with the confirming one on top.
///
/// A [destructive] confirming button is red, for actions that delete or
/// remove something.
class DialogActions extends StatelessWidget {
  const DialogActions({
    super.key,
    required this.confirmLabel,
    required this.onConfirm,
    this.onCancel,
    this.cancelLabel = 'Cancel',
    this.showCancel = true,
    this.destructive = false,
  });

  final String confirmLabel;

  /// Disables the confirming button when null.
  final VoidCallback? onConfirm;

  /// Disables Cancel when null, such as while a request is being sent.
  final VoidCallback? onCancel;
  final String cancelLabel;

  /// Without Cancel there is only the confirming button.
  final bool showCancel;
  final bool destructive;

  /// Space between the buttons.
  static const gap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    final confirm = FilledButton(
      onPressed: onConfirm,
      style: destructive
          ? FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.surface,
            )
          : null,
      child: Text(confirmLabel, textAlign: TextAlign.center),
    );
    if (!showCancel) return confirm;
    final cancel = OutlinedButton(
      onPressed: onCancel,
      child: Text(cancelLabel, textAlign: TextAlign.center),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gap) / 2;
        if (_fits(context, cancelLabel, half) &&
            _fits(context, confirmLabel, half)) {
          return Row(
            children: [
              Expanded(child: cancel),
              const SizedBox(width: gap),
              Expanded(child: confirm),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            confirm,
            const SizedBox(height: AppSpacing.sm),
            cancel,
          ],
        );
      },
    );
  }

  /// Whether a button with [label] fits in [width] on one line.
  static bool _fits(BuildContext context, String label, double width) {
    final style = Theme.of(context).filledButtonTheme.style;
    final padding =
        style?.padding?.resolve(const {}) ??
        const EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style:
            style?.textStyle?.resolve(const {}) ??
            Theme.of(context).textTheme.labelLarge,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final needed = painter.width + padding.horizontal;
    painter.dispose();
    return needed <= width;
  }
}

/// Asks the student to confirm an action, with Cancel and [confirmLabel].
///
/// Completes with true only when they confirm. Cancel, the back button and a
/// tap outside the dialog all complete with false.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  IconData? icon,
  bool destructive = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => CampuslyDialog(
      title: title,
      message: message,
      icon: icon ?? (destructive ? Icons.delete_outline : Icons.help_outline),
      tone: destructive ? AppColors.errorTone : AppColors.accentTone,
      actions: DialogActions(
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
        onCancel: () => Navigator.of(context).pop(false),
        onConfirm: () => Navigator.of(context).pop(true),
      ),
    ),
  );
  return confirmed ?? false;
}

/// Shows a dialog with an icon, title, message and a single button.
/// Completes when the user closes the dialog.
///
/// By default it closes only with its button, so the message is not missed.
Future<void> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  String buttonLabel = 'OK',
  IconData icon = Icons.check_circle_outline,
  CategoryTone tone = AppColors.successTone,
  bool barrierDismissible = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (context) => CampuslyDialog(
      title: title,
      message: message,
      icon: icon,
      tone: tone,
      actions: DialogActions(
        confirmLabel: buttonLabel,
        showCancel: false,
        onConfirm: () => Navigator.of(context).pop(),
      ),
    ),
  );
}
