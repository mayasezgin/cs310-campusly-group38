import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

// A reusable category-based event card.
class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, this.onTap});

  final Event event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = _EventCategoryStyle.fromCategory(event.category);
    final textTheme = Theme.of(context).textTheme;

    final day = event.startAt.day.toString().padLeft(2, '0');

    const months = [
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

    final month = months[event.startAt.month - 1];

    final hour = event.startAt.hour.toString().padLeft(2, '0');
    final minute = event.startAt.minute.toString().padLeft(2, '0');
    final time = '$hour:$minute';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category-colored event artwork.
            Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(color: style.backgroundColor),
              child: Stack(
                children: [
                  Positioned(
                    right: 14,
                    top: -14,
                    child: Icon(
                      style.icon,
                      size: 125,
                      color: style.foregroundColor.withValues(alpha: 0.16),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    top: 18,
                    child: Text(
                      style.label,
                      style: textTheme.labelSmall?.copyWith(
                        color: style.foregroundColor,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    bottom: 17,
                    child: Text(
                      '$day $month',
                      style: textTheme.titleLarge?.copyWith(
                        color: style.foregroundColor,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Event details from the actual Event object.
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: AppIconSize.xs,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        time,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: AppIconSize.xs,
                        color: AppColors.muted,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          event.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'By ${event.organizerName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w400,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_outward,
                        size: AppIconSize.sm,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Icon and label of each event category; the colors come from
// AppColors.eventCategory, shared with every other event view.
class _EventCategoryStyle {
  const _EventCategoryStyle({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String label;

  static _EventCategoryStyle fromCategory(EventCategory category) {
    final tone = AppColors.eventCategory(category);
    final (icon, label) = switch (category) {
      EventCategory.academic => (Icons.school_outlined, 'ACADEMIC'),
      EventCategory.social => (Icons.celebration_outlined, 'SOCIAL'),
      EventCategory.sports => (Icons.sports_basketball_outlined, 'SPORTS'),
      EventCategory.clubs => (Icons.groups_outlined, 'CLUBS'),
    };
    return _EventCategoryStyle(
      backgroundColor: tone.background,
      foregroundColor: tone.foreground,
      icon: icon,
      label: label,
    );
  }
}
