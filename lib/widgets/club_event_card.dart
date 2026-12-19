import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_labels.dart';
import '../utils/event_category_labels.dart';

const _monthsShort = [
  'JAN',
  'FEB',
  'MAR',
  'APR',
  'MAY',
  'JUN',
  'JUL',
  'AUG',
  'SEP',
  'OCT',
  'NOV',
  'DEC',
];

/// Card for an event on the Club Dashboard: a date badge in the category's
/// color, then the category, title, time and location.
class ClubEventCard extends StatelessWidget {
  const ClubEventCard({super.key, required this.event, this.onTap});

  final Event event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final category = AppColors.eventCategory(event.category);
    final time =
        '${timeLabel(TimeOfDay.fromDateTime(event.startAt))}–'
        '${timeLabel(TimeOfDay.fromDateTime(event.endAt))}';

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
                Container(
                  width: 58,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: category.background,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _monthsShort[event.startAt.month - 1],
                        style: AppTextStyles.caption(context)?.copyWith(
                          color: category.foreground,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        '${event.startAt.day}',
                        style: AppTextStyles.sectionTitle(context)?.copyWith(
                          color: category.foreground,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ],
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
