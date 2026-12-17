
import 'package:flutter/material.dart';
import '../models/event.dart';

// A reusable category-based event card.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    this.onTap,
  });

  final Event event;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = _EventCategoryStyle.fromCategory(event.category);

    final day = event.startAt.day.toString().padLeft(2, '0');

    const months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];

    final month = months[event.startAt.month - 1];

    final hour = event.startAt.hour.toString().padLeft(2, '0');
    final minute = event.startAt.minute.toString().padLeft(2, '0');
    final time = '$hour:$minute';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category-colored event artwork.
            Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(
                color: style.backgroundColor,
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: 14,
                    top: -14,
                    child: Icon(
                      style.icon,
                      size: 125,
                      color: style.foregroundColor.withValues(
                        alpha: 0.16,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    top: 18,
                    child: Text(
                      style.label,
                      style: TextStyle(
                        color: style.foregroundColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    bottom: 17,
                    child: Text(
                      '$day $month',
                      style: TextStyle(
                        color: style.foregroundColor,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Event details from the actual Event object.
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
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF153F34),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: 17,
                        color: Color(0xFF64756B),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        time,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64756B),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 17,
                        color: Color(0xFF64756B),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          event.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64756B),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'By ${event.organizerName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF7C8B80),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_outward,
                        size: 18,
                        color: Color(0xFF153F34),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Centralizes the appearance of the four event categories.
class _EventCategoryStyle {
  const _EventCategoryStyle({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String label;

  static _EventCategoryStyle fromCategory(EventCategory category) {
    switch (category) {
      case EventCategory.academic:
        return const _EventCategoryStyle(
          backgroundColor: Color(0xFFEAE3FB),
          foregroundColor: Color(0xFF6740A1),
          icon: Icons.school_outlined,
          label: 'ACADEMIC',
        );

      case EventCategory.social:
        return const _EventCategoryStyle(
          backgroundColor: Color(0xFFFCE4D4),
          foregroundColor: Color(0xFFA34C2C),
          icon: Icons.celebration_outlined,
          label: 'SOCIAL',
        );

      case EventCategory.sports:
        return const _EventCategoryStyle(
          backgroundColor: Color(0xFFE6F4B5),
          foregroundColor: Color(0xFF476B20),
          icon: Icons.sports_basketball_outlined,
          label: 'SPORTS',
        );

      case EventCategory.clubs:
        return const _EventCategoryStyle(
          backgroundColor: Color(0xFFDFEAFC),
          foregroundColor: Color(0xFF355DA0),
          icon: Icons.groups_outlined,
          label: 'CLUBS',
        );
    }
  }
}
