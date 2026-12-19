import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';
import '../state/user_preferences.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/date_labels.dart';
import '../utils/event_category_labels.dart';
import '../widgets/campusly_chip.dart';
import '../widgets/campusly_search_field.dart';
import '../widgets/compact_event_card.dart';
import '../widgets/event_poster.dart';
import '../widgets/student_data_state.dart';
import 'event_details_screen.dart';

/// The Events tab: search, category filters, the next event as a featured
/// card, and every other event as a compact row.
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
    this.now,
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

  /// The current time, for labels such as "Today". Defaults to now.
  final DateTime? now;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String searchQuery = '';
  EventCategory? selectedCategory;

  late final TextEditingController _searchController;

  /// Lists at least this wide show the event rows in two columns.
  static const _twoColumnWidth = 720.0;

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

  void _clearFilters() {
    _searchController.clear();
    setState(() => searchQuery = '');
    _selectCategory(null);
  }

  void _openDetails(Event event) {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            EventDetailsScreen(event: event, savedEvents: widget.savedEvents),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return const ColoredBox(
        color: AppColors.background,
        child: StudentDataStateView.loading(
          message: 'Loading campus events...',
        ),
      );
    }

    if (widget.loadError != null) {
      return ColoredBox(
        color: AppColors.background,
        child: StudentDataStateView.error(
          message: 'Could not load campus events.',
          onRetry: widget.onRetry,
        ),
      );
    }

    if (widget.events.isEmpty) {
      return const ColoredBox(
        color: AppColors.background,
        child: StudentDataStateView.empty(
          message: 'No campus events available yet.',
        ),
      );
    }

    final query = searchQuery.trim().toLowerCase();
    final filteredEvents = widget.events.where((event) {
      final matchesSearch =
          event.title.toLowerCase().contains(query) ||
          event.location.toLowerCase().contains(query) ||
          event.organizerName.toLowerCase().contains(query);
      final matchesCategory =
          selectedCategory == null || event.category == selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

    // The next event is featured only on the unfiltered list.
    final isFiltered = query.isNotEmpty || selectedCategory != null;
    final featured = isFiltered || filteredEvents.isEmpty
        ? null
        : filteredEvents.first;
    final listed = featured == null
        ? filteredEvents
        : filteredEvents.skip(1).toList();
    final now = widget.now ?? DateTime.now();
    final count = filteredEvents.length;

    return ColoredBox(
      color: AppColors.background,
      child: ListenableBuilder(
        listenable: widget.savedEvents,
        builder: (context, _) => ListView(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.pageGutter(MediaQuery.sizeOf(context).width),
            vertical: AppSpacing.lg,
          ),
          children: [
            Semantics(
              header: true,
              child: Text('Events', style: AppTextStyles.screenTitle(context)),
            ),
            const SizedBox(height: AppSpacing.md),
            CampuslySearchField(
              controller: _searchController,
              hintText: 'Search events, places or clubs',
              onChanged: (value) => setState(() => searchQuery = value),
            ),
            const SizedBox(height: AppSpacing.md),
            _CategoryFilters(
              selected: selectedCategory,
              onSelected: _selectCategory,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (featured != null) ...[
              _FeaturedEventCard(
                event: featured,
                now: now,
                isSaved: widget.savedEvents.isSaved(featured.id),
                onToggleSaved: () => widget.savedEvents.toggle(featured.id),
                onTap: () => _openDetails(featured),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
            if (listed.isNotEmpty || isFiltered)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          isFiltered ? 'Results' : 'More events',
                          style: AppTextStyles.sectionTitle(context),
                        ),
                      ),
                    ),
                    Text(
                      '$count ${count == 1 ? 'event' : 'events'}',
                      style: AppTextStyles.caption(
                        context,
                      )?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            if (filteredEvents.isEmpty)
              _NoMatches(onClear: _clearFilters)
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= _twoColumnWidth
                      ? 2
                      : 1;
                  final width =
                      (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                      columns;
                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final event in listed)
                        SizedBox(
                          width: width,
                          child: CompactEventCard(
                            event: event,
                            now: now,
                            isSaved: widget.savedEvents.isSaved(event.id),
                            onToggleSaved: () =>
                                widget.savedEvents.toggle(event.id),
                            onTap: () => _openDetails(event),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// "All" and one chip per category, in a single row that scrolls sideways.
class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({required this.selected, required this.onSelected});

  final EventCategory? selected;
  final ValueChanged<EventCategory?> onSelected;

  static const _allTone = (
    background: AppColors.dining,
    foreground: AppColors.primary,
  );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final category in <EventCategory?>[
            null,
            ...EventCategory.values,
          ]) ...[
            if (category != null) const SizedBox(width: AppSpacing.sm),
            CampuslyChip(
              label: category == null ? 'All' : categoryLabel(category),
              selected: selected == category,
              tone: category == null
                  ? _allTone
                  : AppColors.eventCategory(category),
              onSelected: (_) => onSelected(category),
            ),
          ],
        ],
      ),
    );
  }
}

/// The next upcoming event, with a large poster.
class _FeaturedEventCard extends StatelessWidget {
  const _FeaturedEventCard({
    required this.event,
    required this.now,
    required this.isSaved,
    required this.onToggleSaved,
    required this.onTap,
  });

  final Event event;
  final DateTime now;
  final bool isSaved;
  final VoidCallback onToggleSaved;
  final VoidCallback onTap;

  /// The poster is 16:9, but never taller than this on wide screens.
  static const _maxPosterHeight = 260.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tone = AppColors.eventCategory(event.category);

    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.hero)),
        side: AppBorders.hairline,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => SizedBox(
                    height: math.min(
                      constraints.maxWidth * 9 / 16,
                      _maxPosterHeight,
                    ),
                    child: EventPoster(event: event),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NEXT UP · '
                        '${eventWhenLabel(event.startAt, event.endAt, now).toUpperCase()}',
                        style: AppTextStyles.eyebrow(
                          context,
                        )?.copyWith(color: tone.foreground),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${event.location} · ${event.organizerName}',
                        maxLines: 2,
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
          // Saves without opening the details.
          PositionedDirectional(
            top: AppSpacing.sm,
            end: AppSpacing.sm,
            child: Material(
              color: AppColors.surface,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: isSaved
                    ? 'Unsave ${event.title}'
                    : 'Save ${event.title}',
                onPressed: onToggleSaved,
                color: AppColors.primary,
                icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_outline),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when no event matches the search and category.
class _NoMatches extends StatelessWidget {
  const _NoMatches({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          Text(
            'No matching events found.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body(
              context,
            )?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: onClear,
            child: const Text('Clear search and filters'),
          ),
        ],
      ),
    );
  }
}
