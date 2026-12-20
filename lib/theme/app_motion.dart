import 'package:flutter/widgets.dart';

/// Shared animation durations and curve.
///
/// Motion in Campusly is short and restrained, and it stops when the system
/// asks for reduced motion: read durations through [of].
abstract final class AppMotion {
  /// A small change inside a control, such as a navigation label turning
  /// bold, or tab content fading in.
  static const short = Duration(milliseconds: 150);

  /// A control's selection, such as the navigation indicator growing.
  static const medium = Duration(milliseconds: 200);

  /// The launch animation that turns the "c." mark into the wordmark.
  static const launch = Duration(milliseconds: 400);

  /// How long the finished launch wordmark stays before it fades out.
  static const launchHold = Duration(milliseconds: 800);

  /// Fast at first, then settling: changes start at once and end gently.
  static const curve = Curves.easeOutCubic;

  /// Starts and ends at rest, for something that travels across the screen,
  /// such as the orange dot of the launch animation.
  static const travelCurve = Curves.easeInOutCubic;

  /// Whether the system asks for reduced motion (iOS Reduce Motion, Android
  /// Remove animations).
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or zero when the system asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
