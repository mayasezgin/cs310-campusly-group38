import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shared icon sizes.
abstract final class AppIconSize {
  /// Icons inside a line of small text, such as a time or a location.
  static const double xs = 16;
  static const double sm = 18;

  /// Icons in buttons, chips and text fields.
  static const double md = 20;

  /// Standard icon size, such as app bar and navigation icons.
  static const double lg = 24;
  static const double xl = 32;

  /// Large icon of an empty, error or confirmation state.
  static const double hero = 48;
}

/// Shared border widths and sides.
abstract final class AppBorders {
  /// Width of a hairline border, such as a card's outline.
  static const double thin = 1;

  /// Width of the border of a focused text field.
  static const double focused = 1.5;

  /// Hairline border of cards, panels, inputs and outlined buttons.
  static const hairline = BorderSide(color: AppColors.line, width: thin);
}

/// Shared heights of interactive components.
///
/// None is under 48 dp, the smallest comfortable touch target.
abstract final class AppSizes {
  /// Height of a regular button.
  static const double control = 48;

  /// Height of the main full-width button of a screen.
  static const double primaryButton = 54;

  /// Height of a search bar.
  static const double searchBar = 52;

  /// Side of the rounded icon tile of a Home shortcut.
  static const double shortcutTile = 56;

  /// Height of the bottom navigation bar, above the device's safe area.
  /// Labels are capped at 1.3x text size by Flutter, so they always fit.
  static const double navigationBar = 64;
}
