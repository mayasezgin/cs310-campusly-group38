import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';
import '../utils/event_category_labels.dart';
import 'campusly_network_image.dart';

/// The icon drawn on an event category's artwork.
IconData eventCategoryIcon(EventCategory category) => switch (category) {
  EventCategory.academic => Icons.school_outlined,
  EventCategory.social => Icons.celebration_outlined,
  EventCategory.sports => Icons.sports_basketball_outlined,
  EventCategory.clubs => Icons.groups_outlined,
};

/// An event's poster: the image at [Event.imageUrl], or the artwork of its
/// category.
///
/// The category artwork shows when the event has no image, while the image
/// loads, and when it cannot be loaded (see [CampuslyNetworkImage]). The
/// poster fills the space it is given, so the caller sets its size, for
/// example with a [SizedBox] or an [AspectRatio], and clips its corners with
/// [borderRadius].
///
/// Small posters (shorter than [thumbnailSide]) draw the category icon in
/// the middle; larger ones add the category name, like the event cards did.
class EventPoster extends StatelessWidget {
  const EventPoster({
    super.key,
    required this.event,
    this.borderRadius = BorderRadius.zero,
    this.semanticLabel,
    this.showCategoryLabel = true,
  });

  final Event event;
  final BorderRadius borderRadius;

  /// Whether large artwork shows the category name. Turn it off where the
  /// category is already written next to the poster.
  final bool showCategoryLabel;

  /// Read by screen readers when an image shows. Null keeps the poster out
  /// of the semantics tree, for posters next to the event's title.
  final String? semanticLabel;

  /// Posters with a shorter side below this are drawn as thumbnails.
  static const thumbnailSide = 96.0;

  @override
  Widget build(BuildContext context) {
    return CampuslyNetworkImage(
      url: event.imageUrl,
      fallback: EventCategoryArtwork(
        category: event.category,
        showLabel: showCategoryLabel,
      ),
      borderRadius: borderRadius,
      semanticLabel: semanticLabel,
    );
  }
}

/// The artwork of an event category: its color with its icon, and on larger
/// sizes its name in the top corner.
class EventCategoryArtwork extends StatelessWidget {
  const EventCategoryArtwork({
    super.key,
    required this.category,
    this.showLabel = true,
  });

  final EventCategory category;

  /// Whether large artwork shows the category name.
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final tone = AppColors.eventCategory(category);
    final icon = eventCategoryIcon(category);

    return ExcludeSemantics(
      child: ColoredBox(
        color: tone.background,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            final shortest = math.min(width, height);

            if (!shortest.isFinite || shortest < EventPoster.thumbnailSide) {
              return Center(
                child: Icon(
                  icon,
                  color: tone.foreground,
                  size: shortest.isFinite ? shortest * 0.46 : 24,
                ),
              );
            }

            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  right: -shortest * 0.08,
                  top: -shortest * 0.12,
                  child: Icon(
                    icon,
                    size: shortest * 1.1,
                    color: tone.foreground.withValues(alpha: 0.16),
                  ),
                ),
                if (showLabel)
                  Positioned(
                    left: 18,
                    top: 16,
                    child: Text(
                      categoryLabel(category).toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: tone.foreground,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
