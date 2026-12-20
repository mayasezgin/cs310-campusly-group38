import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The lowercase "campusly." wordmark: dark green letters with an orange
/// period.
///
/// Screen readers read it as "Campusly". If the text size setting makes it
/// wider than the space it has, it shrinks to fit instead of overflowing.
class CampuslyWordmark extends StatelessWidget {
  const CampuslyWordmark({
    super.key,
    this.size = 30,
    this.color = AppColors.primary,
  });

  /// Font size of the letters.
  final double size;

  /// Color of the letters. Keep the default dark green unless the wordmark
  /// sits on a dark background. The period is always [AppColors.brandOrange].
  final Color color;

  /// What screen readers read.
  static const semanticsLabel = 'Campusly';

  /// Style of the letters: the platform's bold sans-serif, tightly spaced.
  /// The launch animation uses it too, so both read as the same wordmark.
  static TextStyle textStyle({required double size, required Color color}) =>
      TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.05 * size,
        height: 1.1,
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text.rich(
          const TextSpan(
            text: 'campusly',
            children: [
              TextSpan(
                text: '.',
                style: TextStyle(color: AppColors.brandOrange),
              ),
            ],
          ),
          maxLines: 1,
          softWrap: false,
          style: textStyle(size: size, color: color),
        ),
      ),
    );
  }
}
