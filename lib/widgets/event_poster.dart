import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/event.dart';
import '../theme/app_colors.dart';
import '../utils/event_category_labels.dart';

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
/// loads, and when it cannot be loaded, so a missing or broken link never
/// leaves a gap or an error on screen. The poster fills the space it is
/// given, so the caller sets its size, for example with a [SizedBox] or an
/// [AspectRatio], and clips its corners with [borderRadius].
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

  /// Largest decoded image side, to keep memory use low for big images.
  static const _maxDecodedSide = 2048;

  @override
  Widget build(BuildContext context) {
    final artwork = EventCategoryArtwork(
      category: event.category,
      showLabel: showCategoryLabel,
    );
    final url = event.imageUrl;

    Widget poster = artwork;
    if (url != null) {
      poster = LayoutBuilder(
        builder: (context, constraints) {
          final image = Image(
            image: _decodeAtDisplaySize(
              NetworkImage(url),
              constraints.biggest,
              MediaQuery.devicePixelRatioOf(context),
            ),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            semanticLabel: semanticLabel,
            excludeFromSemantics: semanticLabel == null,
            // The artwork stays underneath until the first frame arrives,
            // then the image fades in over it.
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded) return child;
              return Stack(
                fit: StackFit.expand,
                children: [
                  artwork,
                  AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: child,
                  ),
                ],
              );
            },
            errorBuilder: (context, error, stackTrace) => artwork,
          );
          return image;
        },
      );
    }

    return ClipRRect(borderRadius: borderRadius, child: poster);
  }

  /// Decodes [image] at about twice the displayed size (the image is
  /// cropped to cover the box, so one side may need more pixels than the
  /// box), and never above [_maxDecodedSide].
  static ImageProvider _decodeAtDisplaySize(
    ImageProvider image,
    Size box,
    double pixelRatio,
  ) {
    final longest = math.max(box.width, box.height);
    if (!longest.isFinite || longest <= 0) return image;
    final side = math.min(_maxDecodedSide, (longest * pixelRatio * 2).ceil());
    return ResizeImage(
      image,
      width: side,
      height: side,
      policy: ResizeImagePolicy.fit,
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
