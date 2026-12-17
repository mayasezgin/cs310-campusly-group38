import 'package:flutter/material.dart';

import '../models/event.dart';
import 'app_spacing.dart';

/// The new Campusly palette, used by the club screens.
abstract final class ClubPalette {
  static const primary = Color(0xFF153F34);
  static const accent = Color(0xFFD8F48A);
  static const background = Color(0xFFF4F5F1);
  static const ink = Color(0xFF172E29);
  static const muted = Color(0xFF68756D);
  static const line = Color(0xFFE4E8E2);

  /// Soft green for small highlights, from the Dining color.
  static const mint = Color(0xFFDCEEE0);

  /// Background and text color for each event category.
  static ({Color background, Color foreground}) category(
    EventCategory category,
  ) => switch (category) {
    EventCategory.academic => (
      background: const Color(0xFFEAE3FB),
      foreground: const Color(0xFF6B49AC),
    ),
    EventCategory.social => (
      background: const Color(0xFFFCE4D4),
      foreground: const Color(0xFFA84C24),
    ),
    EventCategory.sports => (
      background: const Color(0xFFDFEAFC),
      foreground: const Color(0xFF285EAA),
    ),
    EventCategory.clubs => (
      background: const Color(0xFFDCEEE0),
      foreground: const Color(0xFF255B43),
    ),
  };
}

/// Applies the new palette to the club screens below it.
///
/// Wraps a club route, so the screen, its dialogs and its bottom sheets all
/// use the same colors.
class ClubTheme extends StatelessWidget {
  const ClubTheme({super.key, required this.child});

  final Widget child;

  static ThemeData of(ThemeData base) {
    final colors = base.colorScheme.copyWith(
      primary: ClubPalette.primary,
      onPrimary: Colors.white,
      secondaryContainer: ClubPalette.mint,
      onSecondaryContainer: ClubPalette.primary,
      tertiaryContainer: ClubPalette.accent,
      onTertiaryContainer: ClubPalette.primary,
      surface: ClubPalette.background,
      onSurface: ClubPalette.ink,
      onSurfaceVariant: ClubPalette.muted,
      outlineVariant: ClubPalette.line,
      surfaceContainerLow: Colors.white,
      surfaceContainerHigh: Colors.white,
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
    );
    return base.copyWith(
      colorScheme: colors,
      scaffoldBackgroundColor: ClubPalette.background,
      textTheme: base.textTheme.apply(
        bodyColor: ClubPalette.ink,
        displayColor: ClubPalette.ink,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: ClubPalette.background,
        foregroundColor: ClubPalette.primary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: Colors.white,
        shape: rounded,
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: ClubPalette.background,
      ),
      snackBarTheme: base.snackBarTheme.copyWith(
        backgroundColor: ClubPalette.primary,
        behavior: SnackBarBehavior.floating,
        shape: rounded,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: ClubPalette.line),
          backgroundColor: Colors.white,
          shape: rounded,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      Theme(data: of(Theme.of(context)), child: child);
}

/// Dark green header card with a lime star, like the hero in the new design.
class ClubHero extends StatelessWidget {
  const ClubHero({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.child,
  });

  /// Small uppercase line above the title.
  final String eyebrow;
  final String title;
  final String? subtitle;

  /// Optional content under the text, such as a row of numbers.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: ClubPalette.primary,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Stack(
        children: [
          // An icon, not the ✳ character, because Android draws that
          // character as a colored emoji.
          Positioned(
            right: -30,
            top: -30,
            child: Transform.rotate(
              angle: -0.2,
              child: const Icon(
                Icons.emergency,
                size: 150,
                color: ClubPalette.accent,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xxl,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: textTheme.labelSmall?.copyWith(
                    color: ClubPalette.accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  // Keeps long titles clear of the star.
                  padding: const EdgeInsets.only(right: 56),
                  child: Text(
                    title,
                    style: textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    subtitle!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFD6E6D8),
                    ),
                  ),
                ],
                if (child != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  child!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// White rounded card with a thin border, used to group content.
class ClubPanel extends StatelessWidget {
  const ClubPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: ClubPalette.line),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: child,
    );
  }
}
