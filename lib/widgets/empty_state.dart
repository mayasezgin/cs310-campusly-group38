import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import 'campusly_card.dart';

/// Why a list or a page has nothing to show. Each kind has its own icon,
/// color and kind of action, so students can tell them apart at a glance.
enum EmptyStateKind {
  /// Nothing has been added yet.
  empty(Icons.inbox_outlined, AppColors.diningTone),

  /// There is content, but none matches the search or filters.
  noResults(Icons.search_off, AppColors.transportTone),

  /// The content was removed, or is not open to this account.
  unavailable(Icons.visibility_off_outlined, AppColors.inactiveTone),

  /// Loading failed, usually because of the network.
  error(Icons.cloud_off_outlined, AppColors.errorTone);

  const EmptyStateKind(this.icon, this.tone);

  final IconData icon;
  final CategoryTone tone;
}

/// The Campusly empty state: a tinted icon, a short title, one or two
/// sentences and at most one action, in a white card.
///
/// Use [EmptyState.error] for a load error with Try Again and
/// [EmptyState.noResults] for a search with a way to clear it. Leave out the
/// action when the screen already shows the same button nearby.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.kind = EmptyStateKind.empty,
    this.icon,
    this.tone,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.framed = true,
    this.compact = false,
  });

  /// Loading failed. Shows Try Again when [onRetry] is given.
  const EmptyState.error({
    super.key,
    required this.title,
    required this.message,
    VoidCallback? onRetry,
    this.framed = true,
    this.compact = false,
  }) : kind = EmptyStateKind.error,
       icon = null,
       tone = null,
       actionLabel = 'Try Again',
       actionIcon = Icons.refresh,
       onAction = onRetry;

  /// Nothing matches the search or filters. Shows [clearLabel] when
  /// [onClear] is given.
  const EmptyState.noResults({
    super.key,
    required this.title,
    required this.message,
    String clearLabel = 'Clear search and filters',
    VoidCallback? onClear,
    this.framed = true,
    this.compact = false,
  }) : kind = EmptyStateKind.noResults,
       icon = null,
       tone = null,
       actionLabel = clearLabel,
       actionIcon = Icons.filter_alt_off_outlined,
       onAction = onClear;

  final String title;
  final String message;
  final EmptyStateKind kind;

  /// The icon, by default the [kind]'s.
  final IconData? icon;

  /// The soft background and icon color, by default the [kind]'s.
  final CategoryTone? tone;

  final String? actionLabel;
  final IconData? actionIcon;

  /// Shows the action button. Without it there is no button.
  final VoidCallback? onAction;

  /// In a white card. Without the card, for use inside another card.
  final bool framed;

  /// The icon beside the text instead of above it, for small spaces.
  final bool compact;

  /// The text never gets wider than this, so lines stay easy to read.
  static const maxTextWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tone = this.tone ?? kind.tone;
    final iconSide = compact ? 40.0 : 56.0;

    final badge = ExcludeSemantics(
      child: Container(
        width: iconSide,
        height: iconSide,
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(
            compact ? AppRadius.md : AppRadius.lg,
          ),
        ),
        child: Icon(
          icon ?? kind.icon,
          color: tone.foreground,
          size: compact ? AppIconSize.md : AppIconSize.lg + 4,
        ),
      ),
    );
    final align = compact ? TextAlign.start : TextAlign.center;
    final texts = [
      Text(
        title,
        textAlign: align,
        style: (compact ? textTheme.titleSmall : textTheme.titleMedium)
            ?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        message,
        textAlign: align,
        style: (compact ? textTheme.bodySmall : textTheme.bodyMedium)?.copyWith(
          color: AppColors.muted,
        ),
      ),
    ];
    final action = _action();

    final Widget content;
    if (compact) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          badge,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...texts,
                if (action != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  action,
                ],
              ],
            ),
          ),
        ],
      );
    } else {
      content = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxTextWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              badge,
              const SizedBox(height: AppSpacing.md),
              ...texts,
              if (action != null) ...[
                const SizedBox(height: AppSpacing.lg),
                action,
              ],
            ],
          ),
        ),
      );
    }

    final semantic = Semantics(
      container: true,
      // A load error appearing is announced.
      liveRegion: kind == EmptyStateKind.error,
      child: content,
    );
    if (!framed) return semantic;
    return CampuslyCard(
      padding: compact
          ? const EdgeInsets.all(AppSpacing.lg)
          : const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xl,
            ),
      child: semantic,
    );
  }

  /// A filled button to retry or to go on, an outlined one to recover from
  /// a search or reach other content.
  Widget? _action() {
    final onAction = this.onAction;
    final label = actionLabel;
    if (onAction == null || label == null) return null;
    final icon = actionIcon == null
        ? null
        : Icon(actionIcon, size: AppIconSize.md);
    final filled = kind == EmptyStateKind.error || kind == EmptyStateKind.empty;
    if (compact) {
      return TextButton.icon(
        onPressed: onAction,
        icon: icon,
        label: Text(label),
        // Lines the icon up with the text above it.
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSizes.control),
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
        ),
      );
    }
    return filled
        ? FilledButton.icon(onPressed: onAction, icon: icon, label: Text(label))
        : OutlinedButton.icon(
            onPressed: onAction,
            icon: icon,
            label: Text(label),
          );
  }
}
