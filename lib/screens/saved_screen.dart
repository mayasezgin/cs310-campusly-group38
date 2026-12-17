import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';
import '../theme/campusly_style.dart';
import 'event_details_screen.dart';

const _green = Color(0xFF153F34);
const _muted = Color(0xFF638073);
const _cream = CampuslyColors.cream;

class SavedScreen extends StatelessWidget {
  const SavedScreen({
    super.key,
    required this.events,
    required this.savedEvents,
    required this.onExploreEvents,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
  });

  final List<Event> events;
  final SavedEvents savedEvents;
  final VoidCallback onExploreEvents;

  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: savedEvents,
      builder: (context, child) {
        // Use only real events that are currently saved.
        // Missing or deleted events are not displayed.
        final saved =
            events.where((event) => savedEvents.isSaved(event.id)).toList()
              ..sort((a, b) => a.startAt.compareTo(b.startAt));

        final hasSavedIds = savedEvents.savedIds.isNotEmpty;

        final screenWidth = MediaQuery.sizeOf(context).width;
        final horizontalPadding = screenWidth > 1160
            ? (screenWidth - 1100) / 2
            : 20.0;

        return ColoredBox(
          color: _cream,
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 24,
            ),
            children: [
              // PAGE HEADER
              const Text(
                'YOUR CAMPUS COLLECTION',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                ),
              ),

              const SizedBox(height: 10),

              const Text(
                'Saved Events',
                style: TextStyle(
                  color: _green,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Keep all your favorite campus events in one place.',
                style: TextStyle(color: _muted, fontSize: 14),
              ),

              const SizedBox(height: 28),

              if (saved.isEmpty) ...[
                // Saved IDs exist but data is still loading.
                if (hasSavedIds && isLoading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                // Saved IDs exist but the data source failed.
                else if (hasSavedIds && loadError != null)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: _green,
                          size: 38,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          loadError!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _muted, fontSize: 14),
                        ),
                        if (onRetry != null) ...[
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: onRetry,
                            child: const Text('Try Again'),
                          ),
                        ],
                      ],
                    ),
                  )
                // Nothing saved, or saved events no longer exist.
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 46,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCEEE0),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: const Icon(
                            Icons.bookmark_outline,
                            color: _green,
                            size: 36,
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          'Nothing saved yet',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _green,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'Found something interesting? Save an event '
                          'and it will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 24),

                        FilledButton.icon(
                          onPressed: onExploreEvents,
                          icon: const Icon(Icons.explore_outlined),
                          label: const Text('Explore Events'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ] else ...[
                // SAVED EVENT COUNT
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your collection',
                        style: TextStyle(
                          color: _green,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${saved.length} '
                      '${saved.length == 1 ? 'event' : 'events'}',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // RESPONSIVE SAVED EVENT GRID
                LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 16.0;
                    final twoColumns = constraints.maxWidth >= 700;

                    final cardWidth = twoColumns
                        ? (constraints.maxWidth - gap) / 2
                        : constraints.maxWidth;

                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final event in saved)
                          SizedBox(
                            width: cardWidth,
                            child: _SavedEventCard(
                              event: event,
                              savedEvents: savedEvents,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],

              const SizedBox(height: 30),
            ],
          ),
        );
      },
    );
  }
}

// REUSABLE SAVED EVENT CARD
class _SavedEventCard extends StatelessWidget {
  const _SavedEventCard({required this.event, required this.savedEvents});

  final Event event;
  final SavedEvents savedEvents;

  @override
  Widget build(BuildContext context) {
    final palette = _SavedCategoryStyle.fromCategory(event.category);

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

    final date = '${event.startAt.day} ${months[event.startAt.month - 1]}';

    String two(int value) => value.toString().padLeft(2, '0');

    final time = '${two(event.startAt.hour)}:${two(event.startAt.minute)}';

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // TAPPING THE CARD OPENS EVENT DETAILS.
          InkWell(
            onTap: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => EventDetailsScreen(
                    event: event,
                    savedEvents: savedEvents,
                  ),
                ),
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // CATEGORY-COLORED HEADER
                Container(
                  height: 104,
                  width: double.infinity,
                  color: palette.background,
                  child: Stack(
                    children: [
                      Positioned(
                        right: 18,
                        top: -10,
                        child: Icon(
                          palette.icon,
                          size: 118,
                          color: palette.foreground.withValues(alpha: 0.15),
                        ),
                      ),

                      Positioned(
                        left: 18,
                        top: 16,
                        child: Text(
                          palette.label,
                          style: TextStyle(
                            color: palette.foreground,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),

                      Positioned(
                        left: 18,
                        bottom: 15,
                        child: Text(
                          date,
                          style: TextStyle(
                            color: palette.foreground,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // EVENT DETAILS
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _green,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 13),

                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_outlined,
                            size: 17,
                            color: _muted,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            time,
                            style: const TextStyle(color: _muted, fontSize: 13),
                          ),
                        ],
                      ),

                      const SizedBox(height: 9),

                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 17,
                            color: _muted,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              event.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 11),

                      Text(
                        'By ${event.organizerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 1, color: Color(0xFFF0F2EF)),

          // KEEP REMOVE INSIDE CARD FOR EXISTING TESTS.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.bookmark, color: _green, size: 17),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Saved',
                    style: TextStyle(
                      color: _green,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => savedEvents.unsave(event.id),
                  icon: const Icon(Icons.close, size: 17),
                  label: const Text('Remove'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFA34C2C),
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

// CATEGORY COLORS MATCH THE EVENTS DESIGN.
class _SavedCategoryStyle {
  const _SavedCategoryStyle({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.label,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String label;

  static _SavedCategoryStyle fromCategory(EventCategory category) {
    switch (category) {
      case EventCategory.academic:
        return const _SavedCategoryStyle(
          background: Color(0xFFEAE3FB),
          foreground: Color(0xFF6740A1),
          icon: Icons.school_outlined,
          label: 'ACADEMIC',
        );

      case EventCategory.social:
        return const _SavedCategoryStyle(
          background: Color(0xFFFCE4D4),
          foreground: Color(0xFFA34C2C),
          icon: Icons.celebration_outlined,
          label: 'SOCIAL',
        );

      case EventCategory.sports:
        return const _SavedCategoryStyle(
          background: Color(0xFFE6F4B5),
          foreground: Color(0xFF476B20),
          icon: Icons.sports_basketball_outlined,
          label: 'SPORTS',
        );

      case EventCategory.clubs:
        return const _SavedCategoryStyle(
          background: Color(0xFFDFEAFC),
          foreground: Color(0xFF355DA0),
          icon: Icons.groups_outlined,
          label: 'CLUBS',
        );
    }
  }
}
