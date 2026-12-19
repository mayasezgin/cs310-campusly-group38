import 'package:flutter/material.dart';

import '../models/event.dart';
import '../widgets/campusly_card.dart';
import 'app_colors.dart';
import 'app_sizes.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';
import 'app_theme.dart';

/// Names the club screens use for the Campusly palette.
///
/// Every value comes from [AppColors]; prefer [AppColors] in new code.
abstract final class ClubPalette {
  static const primary = AppColors.primary;
  static const accent = AppColors.accent;
  static const background = AppColors.background;
  static const ink = AppColors.ink;
  static const muted = AppColors.muted;
  static const line = AppColors.line;

  /// Soft green for small highlights, from the Dining color.
  static const mint = AppColors.dining;

  /// Background and text color for each event category.
  static CategoryTone category(EventCategory category) =>
      AppColors.eventCategory(category);
}

/// Applies the Campusly theme to the club screens below it, with the two
/// club-only touches: full-width outlined buttons and floating snack bars.
///
/// Wraps a club route, so the screen, its dialogs and its bottom sheets all
/// use the same colors.
class ClubTheme extends StatelessWidget {
  const ClubTheme({super.key, required this.child});

  final Widget child;

  static ThemeData of(ThemeData base) {
    final theme = campuslyTheme(base);
    return theme.copyWith(
      snackBarTheme: theme.snackBarTheme.copyWith(
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.control)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: theme.outlinedButtonTheme.style?.copyWith(
          minimumSize: const WidgetStatePropertyAll(
            Size.fromHeight(AppSizes.control),
          ),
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
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.hero),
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
                color: AppColors.accent,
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
                  style: AppTextStyles.eyebrow(
                    context,
                  )?.copyWith(color: AppColors.accent),
                ),
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  // Keeps long titles clear of the star.
                  padding: const EdgeInsets.only(right: 56),
                  child: Text(
                    title,
                    style: textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      height: 1.1,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    subtitle!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.onPrimaryMuted,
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
///
/// Same as [CampuslyCard]; kept so the club screens don't change.
class ClubPanel extends StatelessWidget {
  const ClubPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) =>
      CampuslyCard(padding: padding, child: child);
}
