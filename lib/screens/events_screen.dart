import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';
import '../state/user_preferences.dart';
import 'event_details_screen.dart';
import '../theme/campusly_style.dart';
import '../widgets/student_data_state.dart';
import '../widgets/event_card.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({
    super.key,
    required this.events,
    required this.savedEvents,
    this.userPreferences,
    this.homeSearchQuery = '',
    this.searchRequestId = 0,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
  });

  final List<Event> events;
  final SavedEvents savedEvents;

  /// Restores the last selected category and stores new selections. When
  /// null, the selection is kept only while the screen is open.
  final UserPreferences? userPreferences;

  final String homeSearchQuery;
  final int searchRequestId;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String searchQuery = '';
  EventCategory? selectedCategory;

  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    searchQuery = widget.homeSearchQuery;
    selectedCategory = widget.userPreferences?.selectedEventCategory;
    _searchController = TextEditingController(text: searchQuery);
  }

  @override
  void didUpdateWidget(covariant EventsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.searchRequestId != oldWidget.searchRequestId) {
      searchQuery = widget.homeSearchQuery;
      selectedCategory = null;
      _searchController.text = searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Shows the events in [category], or all events when it is null, and
  /// remembers the choice for the next app start.
  void _selectCategory(EventCategory? category) {
    setState(() {
      selectedCategory = category;
    });
    widget.userPreferences?.selectEventCategory(category);
  }

  static const cream = CampuslyColors.cream;

  @override
  Widget build(BuildContext context) {
    // while events are loading.
    if (widget.isLoading) {
      return const ColoredBox(
        color: cream,
        child: StudentDataStateView.loading(
          message: 'Loading campus events...',
        ),
      );
    }

    // loading fails.
    if (widget.loadError != null) {
      return ColoredBox(
        color: cream,
        child: StudentDataStateView.error(
          message: 'Could not load campus events.',
          onRetry: widget.onRetry,
        ),
      );
    }

    // if no events exist in the data source.
    if (widget.events.isEmpty) {
      return const ColoredBox(
        color: cream,
        child: StudentDataStateView.empty(
          message: 'No campus events available yet.',
        ),
      );
    }

    final filteredEvents = widget.events.where((event) {
      final query = searchQuery.trim().toLowerCase();

      final matchesSearch =
          event.title.toLowerCase().contains(query) ||
          event.location.toLowerCase().contains(query) ||
          event.organizerName.toLowerCase().contains(query);

      final matchesCategory =
          selectedCategory == null || event.category == selectedCategory;

      return matchesSearch && matchesCategory;
    }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

    final screenWidth = MediaQuery.sizeOf(context).width;

    final horizontalPadding = screenWidth > 1160
        ? (screenWidth - 1100) / 2
        : 20.0;

    return ColoredBox(
      color: cream,
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 24,
        ),
        children: [
          // Campusly 4.0 Events header.
          const Text(
            'DISCOVER YOUR CAMPUS',
            style: TextStyle(
              color: Color(0xFF638073),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Campus Events',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Color(0xFF153F34),
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Discover what is happening on campus.',
            style: TextStyle(fontSize: 14, color: Color(0xFF638073)),
          ),

          const SizedBox(height: 24),

          // Event search bar
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },

            decoration: InputDecoration(
              hintText: 'Search campus events...',
              hintStyle: const TextStyle(
                color: Color(0xFF87958D),
                fontSize: 14,
              ),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF153F34)),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          searchQuery = '';
                        });
                      },
                      icon: const Icon(Icons.close),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 18,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Category filters with Campusly 4.0 colors.
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (final category in <EventCategory?>[
                null,
                ...EventCategory.values,
              ])
                _CampuslyFilterChip(
                  category: category,
                  selected: selectedCategory == category,
                  onSelected: () => _selectCategory(category),
                ),
            ],
          ),

          const SizedBox(height: 24),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Upcoming Events',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF153F34),
                  ),
                ),
              ),
              Text(
                '${filteredEvents.length} '
                '${filteredEvents.length == 1 ? 'event' : 'events'}',
                style: const TextStyle(
                  color: Color(0xFF638073),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (filteredEvents.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No matching events found.',
                  style: TextStyle(color: Colors.black54),
                ),
              ),
            ),

          // Responsive event grid with persistent bookmarks.
          ListenableBuilder(
            listenable: widget.savedEvents,
            builder: (context, child) {
              return LayoutBuilder(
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
                      for (final event in filteredEvents)
                        SizedBox(
                          width: cardWidth,
                          child: Stack(
                            children: [
                              // Shared event card design.
                              EventCard(
                                event: event,
                                onTap: () {
                                  Navigator.push<void>(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (context) => EventDetailsScreen(
                                        event: event,
                                        savedEvents: widget.savedEvents,
                                      ),
                                    ),
                                  );
                                },
                              ),

                              // Save or unsave without opening details.
                              Positioned(
                                top: 10,
                                right: 10,
                                child: Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  child: IconButton(
                                    tooltip:
                                        widget.savedEvents.isSaved(event.id)
                                        ? 'Unsave ${event.title}'
                                        : 'Save ${event.title}',
                                    icon: Icon(
                                      widget.savedEvents.isSaved(event.id)
                                          ? Icons.bookmark
                                          : Icons.bookmark_outline,
                                      color: const Color(0xFF153F34),
                                    ),
                                    onPressed: () {
                                      if (widget.savedEvents.isSaved(
                                        event.id,
                                      )) {
                                        widget.savedEvents.unsave(event.id);
                                      } else {
                                        widget.savedEvents.save(event.id);
                                      }
                                    },
                                  ),
                                ),
                              ),

                              // Existing event urgency indicator.
                              Positioned(
                                top: 73,
                                right: 10,
                                child: _EventUrgencyBadge(event: event),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EventUrgencyBadge extends StatelessWidget {
  const _EventUrgencyBadge({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    String label;
    Color background;
    Color textColor;

    if (!now.isBefore(event.endAt)) {
      label = 'Ended';
      background = const Color(0xFFECECEC);
      textColor = const Color(0xFF666666);
    } else if (!now.isBefore(event.startAt)) {
      label = 'Happening now';
      background = const Color(0xFFFCE8E6);
      textColor = const Color(0xFFA52D29);
    } else {
      final timeLeft = event.startAt.difference(now);

      if (timeLeft <= const Duration(hours: 24)) {
        label = 'Within 24 hours';
        background = const Color(0xFFFCE8E6);
        textColor = const Color(0xFFA52D29);
      } else if (timeLeft <= const Duration(hours: 72)) {
        label = 'Within 3 days';
        background = const Color(0xFFFFF2D9);
        textColor = const Color(0xFF995F13);
      } else {
        label = 'Coming up';
        background = const Color(0xFFE5EBDD);
        textColor = const Color(0xFF244D43);
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CampuslyFilterChip extends StatelessWidget {
  const _CampuslyFilterChip({
    required this.category,
    required this.selected,
    required this.onSelected,
  });

  final EventCategory? category;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final Color background;
    late final Color foreground;

    switch (category) {
      case null:
        label = 'All';
        background = const Color(0xFFDCEEE0);
        foreground = const Color(0xFF153F34);

      case EventCategory.academic:
        label = 'Academic';
        background = const Color(0xFFEAE3FB);
        foreground = const Color(0xFF6740A1);

      case EventCategory.social:
        label = 'Social';
        background = const Color(0xFFFCE4D4);
        foreground = const Color(0xFFA34C2C);

      case EventCategory.sports:
        label = 'Sports';
        background = const Color(0xFFE6F4B5);
        foreground = const Color(0xFF476B20);

      case EventCategory.clubs:
        label = 'Clubs';
        background = const Color(0xFFDFEAFC);
        foreground = const Color(0xFF355DA0);
    }

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      backgroundColor: background,
      selectedColor: foreground,
      showCheckmark: false,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      labelStyle: TextStyle(
        color: selected ? Colors.white : foreground,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    );
  }
}
