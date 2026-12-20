import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_labels.dart';
import '../utils/event_category_labels.dart';
import 'event_poster.dart';
import 'skeleton.dart';

/// Card for an event on the Club Dashboard: its poster thumbnail (or the
/// category artwork), then the category, title, date, time and location.
class ClubEventCard extends StatelessWidget {
  const ClubEventCard({super.key, required this.event, this.onTap});

  final Event event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = AppColors.eventCategory(event.category);
    final time = eventTimeRangeLabel(event.startAt, event.endAt);

    Widget infoRow(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: AppIconSize.xs, color: AppColors.muted),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.caption(
                context,
              )?.copyWith(color: AppColors.muted),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: AppBorders.hairline,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 58,
                  child: EventPoster(
                    event: event,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        categoryLabel(event.category).toUpperCase(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: category.foreground,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        event.title,
                        style: AppTextStyles.cardTitle(context),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      infoRow(Icons.schedule, time),
                      infoRow(Icons.location_on_outlined, event.location),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A placeholder with the size and layout of a [ClubEventCard] with a
/// one-line title, while the club's events load.
class ClubEventCardSkeleton extends StatelessWidget {
  const ClubEventCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final caption = AppTextStyles.caption(context);
    Widget infoRow(double widthFactor) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          const SkeletonBlock(
            width: AppIconSize.xs,
            height: AppIconSize.xs,
            radius: AppRadius.badge / 2,
          ),
          const SizedBox(width: AppSpacing.xs + 2),
          Expanded(
            child: SkeletonLine(style: caption, widthFactor: widthFactor),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.fromBorderSide(AppBorders.hairline),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              const SkeletonBlock(
                width: 58,
                height: 58,
                radius: AppRadius.control,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(
                      style: Theme.of(context).textTheme.labelSmall,
                      widthFactor: 0.3,
                    ),
                    const SizedBox(height: 2),
                    SkeletonLine(
                      style: AppTextStyles.cardTitle(context),
                      widthFactor: 0.7,
                    ),
                    infoRow(0.55),
                    infoRow(0.4),
                  ],
                ),
              ),
              // Where the chevron goes.
              const SizedBox(width: AppIconSize.lg),
            ],
          ),
        ),
      ),
    );
  }
}
