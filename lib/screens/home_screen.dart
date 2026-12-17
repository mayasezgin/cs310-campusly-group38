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

    final upcomingEvents = (events ?? sampleEvents()).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    return Container(
      color: backgroundCream,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Campusly header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Campusly',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: primaryGreen,
                      ),
                    ),
                    Text(
                      'Your campus, connected.',
                      style: TextStyle(
                        fontSize: 13,
                        color: primaryGreen.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Notifications'),
                        content: const Text(
                          'Event reminders will appear here.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: primaryGreen,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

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
