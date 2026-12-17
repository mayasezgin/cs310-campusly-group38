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
    const primaryGreen = CampuslyColors.green;
    const backgroundCream = CampuslyColors.cream;
    const lightGreen = CampuslyColors.lightGreen;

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

            // Featured welcome banner.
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

            // Home Screen shortcuts
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HomeShortcut(
                  icon: Icons.restaurant_menu,
                  label: 'Menu',
                  onTap: () => onTabSelected?.call(1),
                ),
                _HomeShortcut(
                  icon: Icons.event_outlined,
                  label: 'Events',
                  onTap: () => onTabSelected?.call(2),
                ),

                _HomeShortcut(
                  icon: Icons.groups_outlined,
                  label: 'Clubs',
                  onTap: () {
                    Navigator.pushNamed(context, ClubLoginScreen.routeName);
                  },
                ),

                _HomeShortcut(
                  icon: Icons.bookmark_outline,
                  label: 'Saved',
                  onTap: () => onTabSelected?.call(3),
                ),

                _HomeShortcut(
                  icon: Icons.login,
                  label: 'Login',
                  onTap: () {
                    Navigator.pushNamed(context, ClubLoginScreen.routeName);
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Cafeteria section
            const Text(
              "Today's Cafeteria Menu",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: primaryGreen,
              ),
            ),

            const SizedBox(height: 12),

            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/cafeteria.png',
                width: double.infinity,
                height: 230,
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: lightGreen,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fresh meals on campus',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: primaryGreen,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (isLoadingMenu)
                    const Text(
                      "Loading today's menu...",
                      style: TextStyle(color: primaryGreen),
                    )
                  else if (menuLoadError != null) ...[
                    const Text(
                      "Could not load today's menu.",
                      style: TextStyle(color: primaryGreen),
                    ),
                    TextButton(
                      onPressed: onRetryMenu,
                      child: const Text('Try Again'),
                    ),
                  ] else if (todayMenu == null)
                    const Text(
                      'No cafeteria menu published for today yet.',
                      style: TextStyle(color: primaryGreen),
                    )
                  else ...[
                    const Text(
                      'Lunch',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      todayMenu!.lunch.isEmpty
                          ? 'No lunch items listed.'
                          : todayMenu!.lunch
                                .map((item) => item.name)
                                .join(' • '),
                      style: const TextStyle(color: primaryGreen),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Dinner',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      todayMenu!.dinner.isEmpty
                          ? 'No dinner items listed.'
                          : todayMenu!.dinner
                                .map((item) => item.name)
                                .join(' • '),
                      style: const TextStyle(color: primaryGreen),
                    ),
                  ],

                  const SizedBox(height: 12),

                  TextButton.icon(
                    onPressed: () => onTabSelected?.call(1),
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('View Full Menu'),
                  ),
                ],
              ),
            ),

            // Upcoming Events section
            const SizedBox(height: 28),

            const Text(
              'Upcoming Events',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: primaryGreen,
              ),
            ),

            const SizedBox(height: 12),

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
              ...upcomingEvents
                  .take(2)
                  .map(
                    (event) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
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
                        child: EventCard(event: event),
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _HomeShortcut extends StatelessWidget {
  const _HomeShortcut({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF244D43);
    const lightGreen = Color(0xFFE5EBDD);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryGreen, size: 23),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: primaryGreen, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
