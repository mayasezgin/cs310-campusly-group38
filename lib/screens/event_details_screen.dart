import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';
import '../theme/campusly_style.dart';

class EventDetailsScreen extends StatelessWidget {
  const EventDetailsScreen({
    super.key,
    required this.event,
    required this.savedEvents,
  });

  final Event event;
  final SavedEvents savedEvents;

  static const green = CampuslyColors.green;
  static const cream = CampuslyColors.cream;

  String formatDateTime(DateTime date) {
    String two(int number) => number.toString().padLeft(2, '0');

    return '${two(date.day)}/${two(date.month)}/${date.year} '
        'at ${two(date.hour)}:${two(date.minute)}';
  }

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
    final palette = _EventDetailsPalette.fromCategory(event.category);

    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'Event Details',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: cream,
        foregroundColor: green,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListenableBuilder(
        listenable: savedEvents,
        builder: (context, child) {
          final isSaved = savedEvents.isSaved(event.id);

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // CATEGORY-COLORED HERO
                      Container(
                        height: 220,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: palette.background,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              right: -18,
                              top: 12,
                              child: Icon(
                                palette.icon,
                                size: 185,
                                color: palette.foreground.withValues(
                                  alpha: 0.13,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    palette.label,
                                    style: TextStyle(
                                      color: palette.foreground,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      letterSpacing: 1.8,
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        event.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: palette.foreground,
                                          fontSize: 27,
                                          fontWeight: FontWeight.w800,
                                          height: 1.15,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_month_outlined,
                                            size: 17,
                                            color: palette.foreground,
                                          ),
                                          const SizedBox(width: 7),
                                          Flexible(
                                            child: Text(
                                              formatDateTime(event.startAt),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: palette.foreground,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      // EVENT INFORMATION
                      const Text(
                        'Event information',
                        style: TextStyle(
                          color: Color(0xFF153F34),
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 14),

                      LayoutBuilder(
                        builder: (context, constraints) {
                          const gap = 14.0;
                          final twoColumns = constraints.maxWidth >= 680;

                          final itemWidth = twoColumns
                              ? (constraints.maxWidth - gap) / 2
                              : constraints.maxWidth;

                          return Wrap(
                            spacing: gap,
                            runSpacing: gap,
                            children: [
                              SizedBox(
                                width: itemWidth,
                                child: _DetailRow(
                                  icon: Icons.calendar_today_outlined,
                                  label: 'Starts',
                                  value: formatDateTime(event.startAt),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _DetailRow(
                                  icon: Icons.schedule_outlined,
                                  label: 'Ends',
                                  value: formatDateTime(event.endAt),
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _DetailRow(
                                  icon: Icons.location_on_outlined,
                                  label: 'Location',
                                  value: event.location,
                                ),
                              ),
                              SizedBox(
                                width: itemWidth,
                                child: _DetailRow(
                                  icon: Icons.groups_outlined,
                                  label: 'Organizer',
                                  value: event.organizerName,
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 28),

                      // DESCRIPTION
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'About this event',
                              style: TextStyle(
                                color: Color(0xFF153F34),
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              event.description.trim().isEmpty
                                  ? 'No description provided.'
                                  : event.description,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.6,
                                color: Color(0xFF53665C),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // SAVE EVENT BUTTON
                      ElevatedButton.icon(
                        onPressed: () {
                          if (isSaved) {
                            savedEvents.unsave(event.id);
                          } else {
                            savedEvents.save(event.id);
                          }
                        },
                        icon: Icon(
                          isSaved ? Icons.bookmark : Icons.bookmark_outline,
                        ),
                        label: Text(
                          isSaved
                              ? 'Remove Saved Event'
                              : "I'm Going / Save Event",
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF153F34),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // REMINDER PREVIEW BUTTON
                      OutlinedButton.icon(
                        onPressed: () => showReminderPreview(context),
                        icon: const Icon(Icons.notifications_outlined),
                        label: const Text('Set Reminder'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF153F34),
                          minimumSize: const Size.fromHeight(54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          side: const BorderSide(color: Color(0xFFCBD8CF)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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

// REUSABLE INFORMATION CARD
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFDCEEE0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 21, color: const Color(0xFF153F34)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF7A8B80),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF153F34),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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

// MATCH CATEGORY COLORS WITH HOME AND EVENTS
class _EventDetailsPalette {
  const _EventDetailsPalette({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.label,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String label;

  static _EventDetailsPalette fromCategory(EventCategory category) {
    switch (category) {
      case EventCategory.academic:
        return const _EventDetailsPalette(
          background: Color(0xFFEAE3FB),
          foreground: Color(0xFF6740A1),
          icon: Icons.school_outlined,
          label: 'ACADEMIC EVENT',
        );

      case EventCategory.social:
        return const _EventDetailsPalette(
          background: Color(0xFFFCE4D4),
          foreground: Color(0xFFA34C2C),
          icon: Icons.celebration_outlined,
          label: 'SOCIAL EVENT',
        );

      case EventCategory.sports:
        return const _EventDetailsPalette(
          background: Color(0xFFE6F4B5),
          foreground: Color(0xFF476B20),
          icon: Icons.sports_basketball_outlined,
          label: 'SPORTS EVENT',
        );

      case EventCategory.clubs:
        return const _EventDetailsPalette(
          background: Color(0xFFDFEAFC),
          foreground: Color(0xFF355DA0),
          icon: Icons.groups_outlined,
          label: 'CLUB EVENT',
        );
    }
  }
}
