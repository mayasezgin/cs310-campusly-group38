import 'package:flutter/widgets.dart';

/// Shared spacing values for padding, margins and gaps.
///
/// The scale is 4, 8, 12, 16, 24 and 32 dp. Pages use [page] (20 dp) as
/// their outer padding.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Standard outer padding of a page.
  static const double page = 20;

  /// Widest a page's content grows on tablets, desktop and the web.
  static const double maxContentWidth = 1100;

  /// Screen width above which [pageGutter] starts centering the content.
  static const double wideScreenWidth = 1160;

  /// Padding around a whole page.
  static const pagePadding = EdgeInsets.all(page);

  /// Left and right padding of a page.
  static const pageHorizontal = EdgeInsets.symmetric(horizontal: page);

  /// Left and right page padding that also centers the content on wide
  /// screens, so lines never grow wider than [maxContentWidth].
  static double pageGutter(double screenWidth) => screenWidth > wideScreenWidth
      ? (screenWidth - maxContentWidth) / 2
      : page;
}

/// Shared corner radius values.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;

  /// Buttons, text fields and search bars.
  static const double control = 14;
  static const double lg = 18;
  static const double xl = 24;

  /// Fully rounded ends, for chips and pills.
  static const double pill = 999;

  // What each component uses.
  static const double badge = sm;
  static const double button = control;
  static const double input = control;
  static const double search = control;
  static const double card = lg;
  static const double dialog = xl;
  static const double hero = xl;
  static const double chip = pill;
}
