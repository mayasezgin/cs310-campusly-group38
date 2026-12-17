import 'package:flutter/material.dart';

import '../data/sample_menus.dart';
import '../models/menu.dart';
import '../theme/campusly_style.dart';
import '../widgets/student_data_state.dart';

const forestGreen = CampuslyColors.green;
const cream = CampuslyColors.cream;
const lightGreen = CampuslyColors.lightGreen;

const _headingGreen = Color(0xFF153F34);
const _mutedGreen = Color(0xFF638073);

class MenuScreen extends StatefulWidget {
  const MenuScreen({
    super.key,
    this.menus,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
  });

  final List<Menu>? menus;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int selectedDay = 0;

  static const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static const fullWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const months = [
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

  @override
  Widget build(BuildContext context) {
    // Preserve the existing Firestore loading state.
    if (widget.isLoading) {
      return const ColoredBox(
        color: cream,
        child: StudentDataStateView.loading(
          message: 'Loading cafeteria menu...',
        ),
      );
    }

    // Preserve the existing error and retry behavior.
    if (widget.loadError != null) {
      return ColoredBox(
        color: cream,
        child: StudentDataStateView.error(
          message: 'Could not load cafeteria menu.',
          onRetry: widget.onRetry,
        ),
      );
    }

    final menus = widget.menus ?? sampleMenus();

    if (menus.isEmpty) {
      return const ColoredBox(
        color: cream,
        child: StudentDataStateView.empty(
          message: 'No cafeteria menu available yet.',
        ),
      );
    }

    final today = DateTime.now();

    final dates = List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day + index),
    );

    final selectedDate = dates[selectedDay];

    Menu? selectedMenu;

    for (final menu in menus) {
      if (DateUtils.isSameDay(menu.date, selectedDate)) {
        selectedMenu = menu;
        break;
      }
    }

    final formattedDate =
        '${fullWeekdays[selectedDate.weekday - 1]}, '
        '${selectedDate.day} '
        '${months[selectedDate.month - 1]}';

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
          // CAMPUSLY 4.0 PAGE HEADER
          const Text(
            'FRESH ON CAMPUS',
            style: TextStyle(
              color: _mutedGreen,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Cafeteria Menu',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: _headingGreen,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Fresh meals at the main cafeteria.',
            style: TextStyle(color: _mutedGreen, fontSize: 14),
          ),

          const SizedBox(height: 26),

          // WEEKLY SELECTOR HEADING
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Explore the week',
                  style: TextStyle(
                    color: _headingGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                'NEXT 7 DAYS',
                style: TextStyle(
                  color: _mutedGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // SEVEN-DAY SELECTOR
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final date = dates[index];
                final selected = selectedDay == index;

                return Material(
                  color: selected ? _headingGreen : lightGreen,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        selectedDay = index;
                      });
                    },
                    child: SizedBox(
                      width: 76,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            index == 0 ? 'Today' : weekdays[date.weekday - 1],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.white70 : _headingGreen,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: selected ? Colors.white : _headingGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 28),

          // SELECTED DAY HEADER
          Row(
            children: [
              Expanded(
                child: Text(
                  formattedDate,
                  style: const TextStyle(
                    color: _headingGreen,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (selectedDay == 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: lightGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'TODAY',
                    style: TextStyle(
                      color: _headingGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // THE SELECTED DAY MAY NOT HAVE A PUBLISHED MENU.
          if (selectedMenu == null)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    color: _headingGreen,
                    size: 42,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Menu not available yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _headingGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Please check back later.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _mutedGreen, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            // RESPONSIVE LUNCH AND DINNER PANELS
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 16.0;
                final twoColumns = constraints.maxWidth >= 680;

                final sectionWidth = twoColumns
                    ? (constraints.maxWidth - gap) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(
                      width: sectionWidth,
                      child: _MealSection(
                        title: 'Lunch',
                        subtitle: 'Midday selection',
                        icon: Icons.wb_sunny_outlined,
                        background: const Color(0xFFDCEEE0),
                        accent: const Color(0xFF153F34),
                        items: selectedMenu!.lunch,
                      ),
                    ),

                    SizedBox(
                      width: sectionWidth,
                      child: _MealSection(
                        title: 'Dinner',
                        subtitle: 'Evening selection',
                        icon: Icons.nightlight_outlined,
                        background: const Color(0xFFEAE3FB),
                        accent: const Color(0xFF6740A1),
                        items: selectedMenu.dinner,
                      ),
                    ),
                  ],
                );
              },
            ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// A COLORFUL CONTAINER FOR LUNCH OR DINNER
class _MealSection extends StatelessWidget {
  const _MealSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.background,
    required this.accent,
    required this.items,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color background;
  final Color accent;
  final List<MenuItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _headingGreen,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(color: _mutedGreen, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'No $title menu published for this date.',
                style: const TextStyle(color: _mutedGreen, fontSize: 13),
              ),
            )
          else
            for (final item in items) _MealCard(item: item),
        ],
      ),
    );
  }
}

// REUSABLE MEAL CARD USING ACTUAL MENU DATA
class _MealCard extends StatelessWidget {
  const _MealCard({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        child: Row(
          children: [
            SizedBox(
              width: 85,
              child: Text(
                item.category,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _mutedGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: Text(
                item.name,
                style: const TextStyle(
                  color: _headingGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
