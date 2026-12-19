import 'package:flutter/material.dart';

import '../models/club_account.dart';
import '../models/event.dart';
import '../models/menu.dart';
import '../routes/app_tab.dart';
import '../state/saved_events.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../widgets/campusly_card.dart';
import '../widgets/campusly_search_field.dart';
import '../widgets/campusly_wordmark.dart';
import 'community_discovery_screen.dart';
import 'event_details_screen.dart';
import 'saved_events_page.dart';

/// The Home tab: a compact campus dashboard.
///
/// From top to bottom: the wordmark and Profile button, a greeting with
/// today's date, event search, a summary of upcoming events, four shortcuts,
/// the next few events and today's cafeteria menu.
///
/// Everything shown comes from the values passed in. Nothing is made up:
/// with no events or no published menu, Home says so.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onTabSelected,
    this.onCommunitySectionSelected,
    required this.savedEvents,
    this.account,
    this.now,
    this.onSearchSubmitted,
    this.events,
    this.isLoadingEvents = false,
    this.eventsLoadError,
    this.onRetryEvents,
    this.todayMenu,
    this.isLoadingMenu = false,
    this.menuLoadError,
    this.onRetryMenu,
  });

  /// Switches the bottom navigation to a tab, given as an [AppTab] index.
  final ValueChanged<int>? onTabSelected;

  /// Opens the Community tab on a section, for the Showcase and Teams
  /// shortcuts.
  final ValueChanged<CommunitySection>? onCommunitySectionSelected;

  final SavedEvents savedEvents;

  /// The signed-in account, or null for a guest.
  final ClubAccount? account;

  /// The current time, for the date and the 7-day count. Defaults to now.
  final DateTime? now;

  /// Called with the query when a search is submitted.
  final ValueChanged<String>? onSearchSubmitted;

  /// The upcoming events, in any order. Null means none.
  final List<Event>? events;
  final bool isLoadingEvents;
  final String? eventsLoadError;
  final VoidCallback? onRetryEvents;

  /// Today's published menu, or null when there is none.
  final Menu? todayMenu;
  final bool isLoadingMenu;
  final String? menuLoadError;
  final VoidCallback? onRetryMenu;

  /// How many upcoming events Home lists.
  static const maxListedEvents = 3;

  /// Screens at least this wide show the events and the menu side by side.
  static const _twoColumnWidth = 760.0;

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// "Hello, Ada." for a student (first name only), the full name for a
  /// club, and "Hello there." for a guest or an account without a name.
  static String greetingFor(ClubAccount? account) {
    final fullName = account?.name.trim() ?? '';
    if (account == null || fullName.isEmpty) return 'Hello there.';
    final name = account.isClub ? fullName : fullName.split(RegExp(r'\s+'))[0];
    return name.endsWith('.') ? 'Hello, $name' : 'Hello, $name.';
  }

  /// The date as "Friday, 19 December".
  static String formatDate(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';

  @override
  Widget build(BuildContext context) {
    final today = now ?? DateTime.now();
    final upcoming = [...?events]
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final nextWeek = today.add(const Duration(days: 7));
    final showEventList =
        !isLoadingEvents && eventsLoadError == null && upcoming.isNotEmpty;

    void showTab(AppTab tab) => onTabSelected?.call(tab.index);

    final dining = _TodaysDining(
      menu: todayMenu,
      isLoading: isLoadingMenu,
      loadError: menuLoadError,
      onRetry: onRetryMenu,
      onFullMenu: () => showTab(AppTab.dining),
    );

    return ColoredBox(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.pageGutter(MediaQuery.sizeOf(context).width),
          vertical: AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(onProfile: () => showTab(AppTab.profile)),
            const SizedBox(height: AppSpacing.md),
            _Greeting(greeting: greetingFor(account), date: formatDate(today)),
            const SizedBox(height: AppSpacing.lg),
            CampuslySearchField(
              hintText: 'Search events',
              onSubmitted: onSearchSubmitted,
            ),
            const SizedBox(height: AppSpacing.lg),
            _CampusSummary(
              count: upcoming.length,
              countNextWeek: upcoming
                  .where((event) => event.startAt.isBefore(nextWeek))
                  .length,
              isLoading: isLoadingEvents,
              loadError: eventsLoadError,
              onRetry: onRetryEvents,
              onBrowse: () => showTab(AppTab.events),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Shortcut(
                  icon: Icons.restaurant_menu,
                  label: 'Dining',
                  tone: AppColors.diningTone,
                  onTap: () => showTab(AppTab.dining),
                ),
                _Shortcut(
                  icon: Icons.bookmark_outline,
                  label: 'Saved',
                  tone: AppColors.socialTone,
                  onTap: () => SavedEventsPage.open(
                    context,
                    onExploreEvents: () => showTab(AppTab.events),
                  ),
                ),
                _Shortcut(
                  icon: Icons.lightbulb_outline,
                  label: 'Showcase',
                  tone: AppColors.noticesTone,
                  onTap: () => onCommunitySectionSelected?.call(
                    CommunitySection.showcase,
                  ),
                ),
                _Shortcut(
                  icon: Icons.groups_outlined,
                  label: 'Teams',
                  tone: AppColors.academicTone,
                  onTap: () => onCommunitySectionSelected?.call(
                    CommunitySection.collaborate,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            if (!showEventList)
              dining
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final eventList = _UpcomingEvents(
                    events: upcoming.take(maxListedEvents).toList(),
                    savedEvents: savedEvents,
                    onSeeAll: () => showTab(AppTab.events),
                  );
                  if (constraints.maxWidth < _twoColumnWidth) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        eventList,
                        const SizedBox(height: AppSpacing.xl),
                        dining,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: eventList),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(flex: 2, child: dining),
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

/// The wordmark and the Profile button.
class _Header extends StatelessWidget {
  const _Header({required this.onProfile});

  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: CampuslyWordmark(),
          ),
        ),
        IconButton(
          tooltip: 'Profile',
          onPressed: onProfile,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primary,
            side: AppBorders.hairline,
            fixedSize: const Size.square(AppSizes.control),
          ),
          icon: const Icon(Icons.person_outline, size: AppIconSize.lg),
        ),
      ],
    );
  }
}

/// Today's date above "Hello, Ada.".
class _Greeting extends StatelessWidget {
  const _Greeting({required this.greeting, required this.date});

  final String greeting;
  final String date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          date.toUpperCase(),
          style: AppTextStyles.eyebrow(
            context,
          )?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(greeting, style: AppTextStyles.screenTitle(context)),
        ),
      ],
    );
  }
}

/// The dark green card with the number of upcoming events and a link to the
/// Events tab. Shows the loading, error and empty states of the events.
class _CampusSummary extends StatelessWidget {
  const _CampusSummary({
    required this.count,
    required this.countNextWeek,
    required this.isLoading,
    required this.loadError,
    required this.onRetry,
    required this.onBrowse,
  });

  final int count;
  final int countNextWeek;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final message = textTheme.titleMedium?.copyWith(color: AppColors.surface);

    final Widget status;
    if (isLoading) {
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: AppIconSize.sm,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(child: Text('Loading upcoming events...', style: message)),
        ],
      );
    } else if (loadError != null) {
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Could not load upcoming events.', style: message),
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.accent,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            ),
            icon: const Icon(Icons.refresh, size: AppIconSize.md),
            label: const Text('Try Again'),
          ),
        ],
      );
    } else if (count == 0) {
      status = Text('No upcoming events yet.', style: message);
    } else {
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$count',
                  style: textTheme.displaySmall?.copyWith(
                    color: AppColors.surface,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                TextSpan(
                  text: count == 1 ? ' upcoming event' : ' upcoming events',
                  style: message,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$countNextWeek in the next 7 days',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.onPrimaryMuted,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.page),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
      ),
      // Side by side when they fit, otherwise the button goes below.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.lg,
        children: [
          status,
          FilledButton.icon(
            onPressed: onBrowse,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
            ),
            icon: const Icon(Icons.arrow_forward, size: AppIconSize.sm),
            iconAlignment: IconAlignment.end,
            label: const Text('Browse events'),
          ),
        ],
      ),
    );
  }
}

/// A compact shortcut: a tinted icon tile with a label under it.
class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.tone,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final CategoryTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: AppSizes.shortcutTile,
                  height: AppSizes.shortcutTile,
                  decoration: BoxDecoration(
                    color: tone.background,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Icon(
                    icon,
                    color: tone.foreground,
                    size: AppIconSize.lg,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                // One line: with large text the label shrinks to fit its
                // quarter of the row instead of wrapping.
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A section title with a link on the right, such as "See all".
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.sectionTitle(context)),
          ),
        ),
        TextButton.icon(
          onPressed: onAction,
          icon: const Icon(Icons.arrow_forward, size: AppIconSize.xs),
          iconAlignment: IconAlignment.end,
          label: Text(actionLabel),
        ),
      ],
    );
  }
}

/// The next few events as compact rows in one card.
class _UpcomingEvents extends StatelessWidget {
  const _UpcomingEvents({
    required this.events,
    required this.savedEvents,
    required this.onSeeAll,
  });

  final List<Event> events;
  final SavedEvents savedEvents;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          title: 'Upcoming events',
          actionLabel: 'See all',
          onAction: onSeeAll,
        ),
        const SizedBox(height: AppSpacing.sm),
        // A Material, not a CampuslyCard, so the rows' ink shows on it.
        Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
            side: AppBorders.hairline,
          ),
          clipBehavior: Clip.antiAlias,
          child: ListenableBuilder(
            listenable: savedEvents,
            builder: (context, _) => Column(
              children: [
                for (final (index, event) in events.indexed) ...[
                  if (index > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      indent: AppSpacing.lg,
                      endIndent: AppSpacing.lg,
                      color: AppColors.line,
                    ),
                  _EventRow(
                    event: event,
                    isSaved: savedEvents.isSaved(event.id),
                    onToggleSaved: () => savedEvents.toggle(event.id),
                    onOpen: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (context) => EventDetailsScreen(
                          event: event,
                          savedEvents: savedEvents,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One event: date badge, title, time and place, and a bookmark button.
class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.isSaved,
    required this.onToggleSaved,
    required this.onOpen,
  });

  final Event event;
  final bool isSaved;
  final VoidCallback onToggleSaved;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final start = event.startAt;
    final time =
        '${start.hour.toString().padLeft(2, '0')}:'
        '${start.minute.toString().padLeft(2, '0')}';

    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  _DateBadge(
                    date: start,
                    tone: AppColors.eventCategory(event.category),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                          '$time · ${event.location}',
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
          ),
        ),
        // Same tooltips as the Events tab, which screen readers announce.
        IconButton(
          tooltip: isSaved ? 'Unsave ${event.title}' : 'Save ${event.title}',
          onPressed: onToggleSaved,
          color: AppColors.primary,
          icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_outline),
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }
}

/// Month and day of an event in its category color, such as "JAN 10".
class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date, required this.tone});

  final DateTime date;
  final CategoryTone tone;

  static const _months = [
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      label: HomeScreen.formatDate(date),
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minWidth: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _months[date.month - 1],
              style: textTheme.labelSmall?.copyWith(
                color: tone.foreground,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '${date.day}',
              style: textTheme.titleLarge?.copyWith(
                color: tone.foreground,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Today's lunch and dinner from the published menu, with a Full menu link.
class _TodaysDining extends StatelessWidget {
  const _TodaysDining({
    required this.menu,
    required this.isLoading,
    required this.loadError,
    required this.onRetry,
    required this.onFullMenu,
  });

  final Menu? menu;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;
  final VoidCallback onFullMenu;

  @override
  Widget build(BuildContext context) {
    final message = AppTextStyles.body(
      context,
    )?.copyWith(color: AppColors.muted);
    final menu = this.menu;

    final Widget content;
    if (isLoading) {
      content = Row(
        children: [
          const SizedBox.square(
            dimension: AppIconSize.sm,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text("Loading today's menu...", style: message)),
        ],
      );
    } else if (loadError != null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Could not load today's menu.", style: message),
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: AppIconSize.md),
            label: const Text('Try Again'),
          ),
        ],
      );
    } else if (menu == null) {
      content = Text(
        'No cafeteria menu published for today yet.',
        style: message,
      );
    } else {
      content = Column(
        children: [
          _MealLine(
            meal: 'Lunch',
            icon: Icons.wb_sunny_outlined,
            items: menu.lunch,
          ),
          const SizedBox(height: AppSpacing.md),
          _MealLine(
            meal: 'Dinner',
            icon: Icons.nightlight_outlined,
            items: menu.dinner,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          title: "Today's dining",
          actionLabel: 'Full menu',
          onAction: onFullMenu,
        ),
        const SizedBox(height: AppSpacing.sm),
        CampuslyCard(child: content),
      ],
    );
  }
}

/// One meal of the day and its dishes, such as "Lunch: Soup • Rice".
class _MealLine extends StatelessWidget {
  const _MealLine({
    required this.meal,
    required this.icon,
    required this.items,
  });

  final String meal;
  final IconData icon;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dishes = items.isEmpty
        ? 'No ${meal.toLowerCase()} items listed.'
        : items.map((item) => item.name).join(' • ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.dining,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(icon, color: AppColors.onDining, size: AppIconSize.md),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meal,
                style: textTheme.labelLarge?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dishes,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
