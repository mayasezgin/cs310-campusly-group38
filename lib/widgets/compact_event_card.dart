import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../utils/date_labels.dart';
import 'event_poster.dart';
import 'skeleton.dart';

/// A compact event row: a poster thumbnail, when the event happens, its
/// title and place, and an optional bookmark button.
///
/// Used by the Events list, Home and the Club Dashboard. With [framed] it is
/// a white card of its own; without, it is a bare row for grouping several
/// rows in one card, as Home does.
class CompactEventCard extends StatelessWidget {
  const CompactEventCard({
    super.key,
    required this.event,
    required this.onTap,
    this.isSaved = false,
    this.onToggleSaved,
    this.trailing,
    this.now,
    this.framed = true,
  });

  final Event event;

  /// Opens the event, usually its details.
  final VoidCallback onTap;

  /// Whether the event is saved. Shown by the bookmark button.
  final bool isSaved;

  /// Saves or unsaves the event. Null hides the bookmark button.
  final VoidCallback? onToggleSaved;

  /// Shown at the end instead of the bookmark button, such as a chevron.
  final Widget? trailing;

  /// The current time, for "Today" and "Happening now". Defaults to now.
  final DateTime? now;

  final bool framed;

  /// Side of the poster thumbnail.
  static const thumbnailSide = 52.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tone = AppColors.eventCategory(event.category);
    final current = now ?? DateTime.now();
    final when = eventWhenLabel(event.startAt, event.endAt, current);

    final row = Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                10,
                onToggleSaved == null && trailing == null
                    ? AppSpacing.md
                    : AppSpacing.xs,
                10,
              ),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: thumbnailSide,
                    child: EventPoster(
                      event: event,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          when,
                          semanticsLabel: eventWhenSpokenLabel(
                            event.startAt,
                            event.endAt,
                            current,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: tone.foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          event.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (onToggleSaved != null)
          // The same tooltips as everywhere else, read by screen readers.
          IconButton(
            tooltip: isSaved ? 'Unsave ${event.title}' : 'Save ${event.title}',
            onPressed: onToggleSaved,
            color: AppColors.primary,
            icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_outline),
          )
        else
          ?trailing,
        if (onToggleSaved != null || trailing != null)
          const SizedBox(width: AppSpacing.xs),
      ],
    );

    if (!framed) return row;
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        side: AppBorders.hairline,
      ),
      clipBehavior: Clip.antiAlias,
      child: row,
    );
  }
}

/// A placeholder with the size and layout of a [CompactEventCard] with a
/// one-line title, shown while events load. Wrap it in a [SkeletonPulse].
class CompactEventCardSkeleton extends StatelessWidget {
  const CompactEventCardSkeleton({
    super.key,
    this.framed = true,
    this.withSaveButton = true,
  });

  /// In a white card, like [CompactEventCard.framed].
  final bool framed;

  /// Leaves room for the bookmark button.
  final bool withSaveButton;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final row = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        10,
        withSaveButton ? AppSpacing.xs : AppSpacing.md,
        10,
      ),
      child: Row(
        children: [
          const SkeletonBlock(
            width: CompactEventCard.thumbnailSide,
            height: CompactEventCard.thumbnailSide,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(style: textTheme.labelSmall, widthFactor: 0.4),
                const SizedBox(height: 2),
                SkeletonLine(style: textTheme.titleSmall, widthFactor: 0.8),
                const SizedBox(height: 2),
                SkeletonLine(style: textTheme.bodySmall, widthFactor: 0.5),
              ],
            ),
          ),
          if (withSaveButton) ...[
            // Where the 48 dp bookmark button goes.
            const SizedBox.square(
              dimension: AppSizes.control,
              child: Center(
                child: SkeletonBlock(
                  width: AppIconSize.md,
                  height: AppIconSize.md,
                  radius: AppRadius.badge / 2,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
    if (!framed) return row;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.fromBorderSide(AppBorders.hairline),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: row,
    );
  }
}
