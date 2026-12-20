import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/initials.dart';

/// A circle with the initials of [name], or a person icon when the name is
/// blank. Screen readers skip it: the name is always written next to it.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.tone = AppColors.diningTone,
  });

  final String name;
  final double size;

  /// Background and letter colors.
  final CategoryTone tone;

  @override
  Widget build(BuildContext context) {
    final initials = initialsFor(name);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tone.background,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: initials.isEmpty
                ? Icon(
                    Icons.person_outline,
                    color: tone.foreground,
                    size: size / 2,
                  )
                // Initials scale with the circle, not with the text size
                // setting, so they always fit.
                : MediaQuery.withNoTextScaling(
                    child: Text(
                      initials,
                      maxLines: 1,
                      style: TextStyle(
                        color: tone.foreground,
                        fontSize: size * (initials.length > 1 ? 0.36 : 0.42),
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
