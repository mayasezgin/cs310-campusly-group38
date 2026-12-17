import 'package:flutter/material.dart';
import '../data/sample_events.dart';
import '../widgets/event_card.dart';
import '../state/saved_events.dart';
import 'event_details_screen.dart';
import 'club/club_login_screen.dart';
import '../theme/campusly_style.dart';
import '../models/event.dart';
import '../widgets/student_data_state.dart';
import '../models/menu.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onTabSelected,
    required this.savedEvents,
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

  final ValueChanged<int>? onTabSelected;
  final SavedEvents savedEvents;
  final ValueChanged<String>? onSearchSubmitted;
  final List<Event>? events;
  final bool isLoadingEvents;
  final String? eventsLoadError;
  final VoidCallback? onRetryEvents;
  final Menu? todayMenu;
  final bool isLoadingMenu;
  final String? menuLoadError;
  final VoidCallback? onRetryMenu;

  @override
  Widget build(BuildContext context) {
    const backgroundCream = CampuslyColors.cream;

    // Campusly 4.0 colors for the redesigned Home screen.
    const brandGreen = Color(0xFF075A43);
    const heroGreen = Color(0xFF152B24);
    const limeAccent = Color(0xFFD5FA65);

    final today = DateTime.now();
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
    const weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

    final upcomingEvents = (events ?? sampleEvents()).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    return Container(
      color: backgroundCream,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.sizeOf(context).width > 1160
              ? (MediaQuery.sizeOf(context).width - 1100) / 2
              : 20,
          vertical: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Campusly 4.0 branding and notifications.
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Campus',
                              style: TextStyle(color: brandGreen),
                            ),
                            TextSpan(
                              text: 'ly',
                              style: TextStyle(color: Color(0xFFF36A42)),
                            ),
                          ],
                        ),
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const Text(
                        'YOUR CAMPUS, CONNECTED.',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: Color(0xFF64756B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Notifications'),
                        content: const Text(
                          'Event reminders will appear here.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: brandGreen,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Welcome area with today's date.
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'YOUR CAMPUS · TODAY',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF668271),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Hello, student.',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: Color(0xFF18231E),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Here's what's happening today.",
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64756B),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 68,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E7DF)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        months[today.month - 1],
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64756B),
                        ),
                      ),
                      Text(
                        '${today.day}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: brandGreen,
                        ),
                      ),
                      Text(
                        weekdays[today.weekday - 1],
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64756B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Featured welcome banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [heroGreen, Color(0xFF24543B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                    right: -24,
                    top: -24,
                    child: Icon(
                      Icons.auto_awesome,
                      size: 125,
                      color: limeAccent.withValues(alpha: 0.18),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'YOUR DAY AT A GLANCE',
                        style: TextStyle(
                          color: limeAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Make today a\ngood campus day.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 31,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Discover upcoming events and everything '
                        'happening on campus.',
                        style: TextStyle(
                          color: Color(0xFFE0EAE2),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => onTabSelected?.call(2),
                        style: FilledButton.styleFrom(
                          backgroundColor: limeAccent,
                          foregroundColor: heroGreen,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 13,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.arrow_outward, size: 18),
                        label: const Text(
                          'Explore events',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Search field
            TextField(
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                onSearchSubmitted?.call(value);
              },
              decoration: InputDecoration(
                hintText: 'Search campus events...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Campusly 4.0 quick access
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Explore campus',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF153F34),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pushNamed(context, ClubLoginScreen.routeName);
                  },
                  icon: const Icon(Icons.login, size: 18),
                  label: const Text('Club login'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF153F34),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Four columns on wider screens, two on mobile
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 12.0;
                final columns = constraints.maxWidth < 600 ? 2 : 4;
                final tileWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: tileWidth,
                      child: _HomeShortcut(
                        icon: Icons.restaurant_menu,
                        label: 'Dining',
                        backgroundColor: const Color(0xFFDCEEE0),
                        foregroundColor: const Color(0xFF175638),
                        onTap: () => onTabSelected?.call(1),
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _HomeShortcut(
                        icon: Icons.calendar_month_outlined,
                        label: 'Events',
                        backgroundColor: const Color(0xFFDFEAFC),
                        foregroundColor: const Color(0xFF355DA0),
                        onTap: () => onTabSelected?.call(2),
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _HomeShortcut(
                        icon: Icons.groups_outlined,
                        label: 'Clubs',
                        backgroundColor: const Color(0xFFEAE3FB),
                        foregroundColor: const Color(0xFF6740A1),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            ClubLoginScreen.routeName,
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: tileWidth,
                      child: _HomeShortcut(
                        icon: Icons.bookmark_outline,
                        label: 'Saved',
                        backgroundColor: const Color(0xFFFCE4D4),
                        foregroundColor: const Color(0xFFA34C2C),
                        onTap: () => onTabSelected?.call(3),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 28),

            // Campusly 4.0 cafeteria preview.
            Row(
              children: [
                const Expanded(
                  child: Text(
                    "Today's Cafeteria Menu",
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF153F34),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onTabSelected?.call(1),
                  icon: const Icon(Icons.arrow_outward, size: 17),
                  label: const Text('Full menu'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF153F34),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFDCEEE0),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.restaurant_menu,
                          color: Color(0xFF153F34),
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fresh meals on campus',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF153F34),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Your daily cafeteria selection',
                              style: TextStyle(
                                color: Color(0xFF587566),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Preserve the existing Firebase loading state.
                  if (isLoadingMenu)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF153F34),
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              "Loading today's menu...",
                              style: TextStyle(color: Color(0xFF153F34)),
                            ),
                          ),
                        ],
                      ),
                    )
                  // Preserve error handling and the retry callback.
                  else if (menuLoadError != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Could not load today's menu.",
                            style: TextStyle(color: Color(0xFF153F34)),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: onRetryMenu,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try Again'),
                          ),
                        ],
                      ),
                    )
                  // No published menu is a valid empty state.
                  else if (todayMenu == null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'No cafeteria menu published for today yet.',
                        style: TextStyle(
                          color: Color(0xFF52695B),
                          fontSize: 13,
                        ),
                      ),
                    )
                  // Display the actual menu supplied by Firebase.
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final lunchCard = _HomeMealPreviewCard(
                          title: 'Lunch',
                          icon: Icons.wb_sunny_outlined,
                          iconColor: const Color(0xFFC88224),
                          items: todayMenu!.lunch,
                        );

                        final dinnerCard = _HomeMealPreviewCard(
                          title: 'Dinner',
                          icon: Icons.nightlight_outlined,
                          iconColor: const Color(0xFF5877B6),
                          items: todayMenu!.dinner,
                        );

                        if (constraints.maxWidth < 540) {
                          return Column(
                            children: [
                              lunchCard,
                              const SizedBox(height: 12),
                              dinnerCard,
                            ],
                          );
                        }

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: lunchCard),
                            const SizedBox(width: 12),
                            Expanded(child: dinnerCard),
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),

            // Campusly 4.0 upcoming events section.
            const SizedBox(height: 30),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Happening on campus',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF153F34),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onTabSelected?.call(2),
                  icon: const Icon(Icons.arrow_outward, size: 17),
                  label: const Text('See all'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF153F34),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            if (isLoadingEvents)
              const StudentDataStateView.loading(
                message: 'Loading upcoming events...',
              )
            else if (eventsLoadError != null)
              StudentDataStateView.error(
                message: 'Could not load upcoming events.',
                onRetry: onRetryEvents,
              )
            else if (upcomingEvents.isEmpty)
              const StudentDataStateView.empty(
                message: 'No upcoming events available yet.',
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 14.0;
                  final twoColumns = constraints.maxWidth >= 700;

                  final cardWidth = twoColumns
                      ? (constraints.maxWidth - gap) / 2
                      : constraints.maxWidth;

                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: upcomingEvents.take(2).map((event) {
                      return SizedBox(
                        width: cardWidth,
                        child: EventCard(
                          event: event,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (context) => EventDetailsScreen(
                                  event: event,
                                  savedEvents: savedEvents,
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeShortcut extends StatelessWidget {
  const _HomeShortcut({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 116,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: foregroundColor, size: 30),
              const SizedBox(height: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeMealPreviewCard extends StatelessWidget {
  const _HomeMealPreviewCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) {
    final description = items.isEmpty
        ? title == 'Lunch'
            ? 'No lunch items listed.'
            : 'No dinner items listed.'
        : items.map((item) => item.name).join(' • ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: iconColor,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF153F34),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              height: 1.6,
              color: Color(0xFF52695B),
            ),
          ),
        ],
      ),
    );
  }
}

