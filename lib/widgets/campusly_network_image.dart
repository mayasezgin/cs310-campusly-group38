import 'dart:math' as math;

import 'package:flutter/material.dart';

/// An image from the web over a [fallback], used for event posters and
/// project images.
///
/// The fallback shows when there is no [url], while the image loads, and
/// when it cannot be loaded, so a missing or broken link never leaves a gap
/// or an error on screen. The image fades in over the fallback once it
/// arrives. It fills the space it is given, so the caller sets its size,
/// and is decoded at about the size it is shown, to keep memory use low.
class CampuslyNetworkImage extends StatelessWidget {
  const CampuslyNetworkImage({
    super.key,
    required this.url,
    required this.fallback,
    this.borderRadius = BorderRadius.zero,
    this.semanticLabel,
  });

  /// The image's address, or null for no image.
  final String? url;

  /// Shown without an image, while it loads and when it fails.
  final Widget fallback;

  final BorderRadius borderRadius;

  /// Read by screen readers when the image shows. Null keeps the image out
  /// of the semantics tree, for images next to their own title.
  final String? semanticLabel;

  /// Largest decoded image side.
  static const _maxDecodedSide = 2048;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    Widget child = fallback;
    if (url != null && url.isNotEmpty) {
      child = LayoutBuilder(
        builder: (context, constraints) => Image(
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
          // The fallback stays underneath until the first frame arrives,
          // then the image fades in over it.
          frameBuilder: (context, image, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return image;
            return Stack(
              fit: StackFit.expand,
              children: [
                fallback,
                AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: image,
                ),
              ],
            );
          },
          errorBuilder: (context, error, stackTrace) => fallback,
        ),
      );
    }
    return ClipRRect(borderRadius: borderRadius, child: child);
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
