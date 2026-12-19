import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_labels.dart';
import '../utils/event_category_labels.dart';
import '../widgets/campusly_card.dart';
import '../widgets/event_poster.dart';

/// One event: its poster, title, category, organizer, date, time, place and
/// description, with a button to save it.
class EventDetailsScreen extends StatelessWidget {
  const EventDetailsScreen({
    super.key,
    required this.event,
    required this.savedEvents,
  });

  final Event event;
  final SavedEvents savedEvents;

  /// The page content is at most this wide on large screens.
  static const _maxContentWidth = 720.0;

  /// The poster is 16:9, but never taller than this.
  static const _maxPosterHeight = 320.0;

  // This is only a preview. Real notifications are not enabled.
  void showReminderPreview(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reminder Preview'),
        content: Text(
          'A reminder for "${event.title}" would be '
          'scheduled 30 minutes before the event.\n\n'
          'Actual notifications are not enabled yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tone = AppColors.eventCategory(event.category);
    final description = event.description.trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0,
      ),
      body: ListenableBuilder(
        listenable: savedEvents,
        builder: (context, _) {
          final isSaved = savedEvents.isSaved(event.id);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) => SizedBox(
                          height: math.min(
                            constraints.maxWidth * 9 / 16,
                            _maxPosterHeight,
                          ),
                          child: EventPoster(
                            event: event,
                            borderRadius: BorderRadius.circular(AppRadius.hero),
                            semanticLabel: 'Poster for ${event.title}',
                            // The category is written below the poster.
                            showCategoryLabel: false,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: tone.background,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            categoryLabel(event.category),
                            style: textTheme.labelLarge?.copyWith(
                              color: tone.foreground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Semantics(
                        header: true,
                        child: Text(
                          event.title,
                          style: AppTextStyles.screenTitle(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'By ${event.organizerName}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      CampuslyCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          children: [
                            _InfoRow(
                              icon: Icons.calendar_today_outlined,
                              text: fullDateLabel(event.startAt),
                            ),
                            const Divider(height: 1, color: AppColors.line),
                            _InfoRow(
                              icon: Icons.schedule_outlined,
                              text: clockRangeLabel(event.startAt, event.endAt),
                            ),
                            const Divider(height: 1, color: AppColors.line),
                            _InfoRow(
                              icon: Icons.location_on_outlined,
                              text: event.location,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Semantics(
                        header: true,
                        child: Text(
                          'About',
                          style: AppTextStyles.sectionTitle(context),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        description.isEmpty
                            ? 'No description provided.'
                            : description,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.ink,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      FilledButton.icon(
                        onPressed: () => savedEvents.toggle(event.id),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSizes.primaryButton,
                          ),
                        ),
                        icon: Icon(
                          isSaved ? Icons.bookmark : Icons.bookmark_outline,
                        ),
                        label: Text(
                          isSaved ? 'Remove from saved' : 'Save event',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: () => showReminderPreview(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSizes.primaryButton,
                          ),
                        ),
                        icon: const Icon(Icons.notifications_outlined),
                        label: const Text('Set reminder'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// An icon and a line of event information, such as the date.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: AppIconSize.md, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
