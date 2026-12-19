import 'package:flutter/material.dart';

/// The Campusly type system.
///
/// Text uses the platform's system sans-serif: San Francisco on iOS and
/// macOS, Roboto on Android. No font family is set, so Flutter picks it from
/// the platform. Headings are bold with tight letter spacing; editorial
/// headings can add an italic serif accent with [AppTextStyles.serifAccent].
abstract final class AppTypography {
  /// Serif for editorial accents. Georgia ships with iOS and macOS; Android
  /// falls back to its own serif.
  static const serifFamily = 'Georgia';
  static const serifFallback = ['Times New Roman', 'Noto Serif', 'serif'];

  /// Size of the bottom navigation labels.
  static const double navigationLabelSize = 12;

  /// Applies the Campusly weights, letter spacing and line heights to the
  /// platform's [base] text theme, keeping its font family and sizes.
  ///
  /// Line heights are never taller than Material's, so text needs no more
  /// room than before and layouts keep working at large text sizes.
  static TextTheme textTheme(TextTheme base, {required Color color}) {
    TextStyle? heading(
      TextStyle? style, {
      required FontWeight weight,
      required double spacing,
      required double height,
    }) => style?.copyWith(
      fontWeight: weight,
      letterSpacing: spacing,
      height: height,
    );

    TextStyle? text(
      TextStyle? style, {
      FontWeight? weight,
      required double spacing,
    }) => style?.copyWith(fontWeight: weight, letterSpacing: spacing);

    const bold = FontWeight.w800;
    const semibold = FontWeight.w600;

    return base
        .copyWith(
          displayLarge: heading(
            base.displayLarge,
            weight: bold,
            spacing: -1.6,
            height: 1.05,
          ),
          displayMedium: heading(
            base.displayMedium,
            weight: bold,
            spacing: -1.4,
            height: 1.08,
          ),
          displaySmall: heading(
            base.displaySmall,
            weight: bold,
            spacing: -1.2,
            height: 1.1,
          ),
          headlineLarge: heading(
            base.headlineLarge,
            weight: bold,
            spacing: -1,
            height: 1.12,
          ),
          headlineMedium: heading(
            base.headlineMedium,
            weight: bold,
            spacing: -0.8,
            height: 1.14,
          ),
          headlineSmall: heading(
            base.headlineSmall,
            weight: FontWeight.w700,
            spacing: -0.6,
            height: 1.18,
          ),
          titleLarge: heading(
            base.titleLarge,
            weight: FontWeight.w700,
            spacing: -0.4,
            height: 1.22,
          ),
          titleMedium: text(base.titleMedium, weight: semibold, spacing: -0.2),
          titleSmall: text(base.titleSmall, weight: semibold, spacing: -0.1),
          bodyLarge: text(base.bodyLarge, spacing: -0.1),
          bodyMedium: text(base.bodyMedium, spacing: 0),
          bodySmall: text(base.bodySmall, spacing: 0),
          labelLarge: text(base.labelLarge, weight: semibold, spacing: 0),
          labelMedium: text(base.labelMedium, weight: semibold, spacing: 0.1),
          labelSmall: text(base.labelSmall, weight: semibold, spacing: 0.3),
        )
        .apply(bodyColor: color, displayColor: color);
  }
}

/// Shared text styles, built on top of the theme so that the font and the
/// text color always come from one place.
abstract final class AppTextStyles {
  static TextTheme _theme(BuildContext context) => Theme.of(context).textTheme;

  /// Big title at the top of a screen.
  static TextStyle? screenTitle(BuildContext context) =>
      _theme(context).headlineMedium;

  /// Title of a section or a highlighted box.
  static TextStyle? sectionTitle(BuildContext context) =>
      _theme(context).titleLarge;

  /// Title inside a card or an empty state.
  static TextStyle? cardTitle(BuildContext context) =>
      _theme(context).titleMedium;

  /// Title of a small info box.
  static TextStyle? boxTitle(BuildContext context) =>
      _theme(context).titleSmall;

  /// Label above a form field.
  static TextStyle? fieldLabel(BuildContext context) =>
      _theme(context).labelLarge;

  /// Regular text.
  static TextStyle? body(BuildContext context) => _theme(context).bodyMedium;

  /// Small helper text.
  static TextStyle? caption(BuildContext context) => _theme(context).bodySmall;

  /// Small uppercase line above a title, such as "YOUR CAMPUS · TODAY".
  /// Pass the text already in uppercase.
  static TextStyle? eyebrow(BuildContext context) => _theme(
    context,
  ).labelSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.4);

  /// Text of the buttons.
  static const button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  /// Italic serif accent for an editorial heading, for example the word
  /// "good" in "Make today a good campus day.". Keeps the size and color of
  /// [base].
  static TextStyle serifAccent([TextStyle? base]) =>
      (base ?? const TextStyle()).copyWith(
        fontFamily: AppTypography.serifFamily,
        fontFamilyFallback: AppTypography.serifFallback,
        fontStyle: FontStyle.italic,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.2,
      );
}
