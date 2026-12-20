import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';
import '../theme/app_colors.dart';
import '../theme/campusly_style.dart';
import '../widgets/empty_state.dart';
import '../widgets/event_poster.dart';
import '../widgets/skeleton.dart';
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
                  const _SavedEventsSkeleton()
                // Saved IDs exist but the data source failed.
                else if (hasSavedIds && loadError != null)
                  EmptyState.error(
                    title: 'Could not load your saved events',
                    message: loadError!,
                    onRetry: onRetry,
                  )
                // Saved events that were removed or have ended.
                else if (hasSavedIds)
                  EmptyState(
                    kind: EmptyStateKind.unavailable,
                    icon: Icons.event_busy_outlined,
                    title: 'Your saved events are no longer listed',
                    message:
                        'They have ended or were removed by their '
                        'organizers. Find new events to save.',
                    actionLabel: 'Explore Events',
                    actionIcon: Icons.explore_outlined,
                    onAction: onExploreEvents,
                  )
                // Nothing saved yet.
                else
                  EmptyState(
                    icon: Icons.bookmark_outline,
                    tone: AppColors.socialTone,
                    title: 'Nothing saved yet',
                    message:
                        'Found something interesting? Save an event and it '
                        'will appear here.',
                    actionLabel: 'Explore Events',
                    actionIcon: Icons.explore_outlined,
                    onAction: onExploreEvents,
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
    final palette = AppColors.eventCategory(event.category);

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
                // POSTER, OR THE CATEGORY ARTWORK, WITH THE DATE.
                SizedBox(
                  height: 120,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      EventPoster(event: event),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            date,
                            style: TextStyle(
                              color: palette.foreground,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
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

/// Placeholders shaped like the saved event cards: a poster strip, three
/// lines and the footer, while the events load.
class _SavedEventsSkeleton extends StatelessWidget {
  const _SavedEventsSkeleton();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget card() => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SkeletonBlock(height: 120, radius: 0),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(style: textTheme.titleMedium, widthFactor: 0.7),
                const SizedBox(height: 13),
                SkeletonLine(style: textTheme.bodySmall, widthFactor: 0.5),
                const SizedBox(height: 9),
                SkeletonLine(style: textTheme.bodySmall, widthFactor: 0.6),
              ],
            ),
          ),
        ],
      ),
    );
    return SkeletonPulse(
      label: 'Loading your saved events',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [card(), const SizedBox(height: 16), card()],
      ),
    );
  }
}
