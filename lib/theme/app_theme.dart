import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_sizes.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

/// Builds the Campusly theme: colors, typography and the look of the shared
/// components (buttons, text fields, search bars, chips and cards).
abstract final class AppTheme {
  static const _colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.dining,
    onPrimaryContainer: AppColors.primary,
    secondary: AppColors.onDining,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.dining,
    onSecondaryContainer: AppColors.primary,
    tertiary: AppColors.onNotices,
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.accent,
    onTertiaryContainer: AppColors.primary,
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorSoft,
    onErrorContainer: AppColors.onErrorSoft,
    surface: AppColors.background,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.background,
    surfaceContainerHigh: AppColors.surface,
    surfaceContainerHighest: Color(0xFFECEFEA),
    outline: Color(0xFF747F78),
    outlineVariant: AppColors.line,
    inverseSurface: AppColors.primary,
    onInverseSurface: Colors.white,
    inversePrimary: AppColors.accent,
    surfaceTint: Colors.transparent,
  );

  /// The light Campusly theme for [platform], or for the current platform
  /// when null.
  static ThemeData light({TargetPlatform? platform}) {
    const colors = _colorScheme;
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      platform: platform,
    );
    final textTheme = AppTypography.textTheme(
      base.textTheme,
      color: AppColors.ink,
    );
    // ThemeData adds the font sizes to its text theme only when Theme.of
    // reads it, so the component styles below take theirs from this copy.
    final sized = base.typography.englishLike.merge(textTheme);

    const controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
    );
    const minimumControlSize = Size(64, AppSizes.control);
    const controlPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.page,
      vertical: AppSpacing.md,
    );
    final buttonText = AppTextStyles.button.copyWith(
      fontSize: sized.labelLarge?.fontSize,
    );

    OutlineInputBorder inputBorder(
      Color color, [
      double width = AppBorders.thin,
    ]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.input),
      borderSide: BorderSide(color: color, width: width),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,
      primaryTextTheme: AppTypography.textTheme(
        base.primaryTextTheme,
        color: Colors.white,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: AppBorders.thin,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: sized.titleLarge?.copyWith(color: AppColors.primary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: AppSizes.navigationBar,
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return sized.labelMedium?.copyWith(
            fontSize: AppTypography.navigationLabelSize,
            color: selected ? AppColors.primary : AppColors.muted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: AppIconSize.lg,
            color: states.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.muted,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: minimumControlSize,
          padding: controlPadding,
          shape: controlShape,
          textStyle: buttonText,
          iconSize: AppIconSize.md,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: minimumControlSize,
          padding: controlPadding,
          shape: controlShape,
          textStyle: buttonText,
          iconSize: AppIconSize.md,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          backgroundColor: AppColors.surface,
          side: AppBorders.hairline,
          minimumSize: minimumControlSize,
          padding: controlPadding,
          shape: controlShape,
          textStyle: buttonText,
          iconSize: AppIconSize.md,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          shape: controlShape,
          textStyle: buttonText,
          iconSize: AppIconSize.sm,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary,
          selectedBackgroundColor: AppColors.primary,
          selectedForegroundColor: Colors.white,
          side: AppBorders.hairline,
          shape: controlShape,
          textStyle: buttonText,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        prefixIconColor: AppColors.primary,
        suffixIconColor: AppColors.muted,
        border: inputBorder(AppColors.line),
        enabledBorder: inputBorder(AppColors.line),
        disabledBorder: inputBorder(AppColors.line),
        focusedBorder: inputBorder(AppColors.primary, AppBorders.focused),
        errorBorder: inputBorder(AppColors.error),
        focusedErrorBorder: inputBorder(AppColors.error, AppBorders.focused),
        errorMaxLines: 2,
      ),
      searchBarTheme: SearchBarThemeData(
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: const WidgetStatePropertyAll(AppColors.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        side: const WidgetStatePropertyAll(AppBorders.hairline),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.search)),
          ),
        ),
        constraints: const BoxConstraints(minHeight: AppSizes.searchBar),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        disabledColor: AppColors.line,
        checkmarkColor: Colors.white,
        showCheckmark: false,
        side: AppBorders.hairline,
        shape: const StadiumBorder(),
        labelStyle: sized.labelLarge?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.primary,
          ),
        ),
        iconTheme: const IconThemeData(size: AppIconSize.sm),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
          side: AppBorders.hairline,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.dialog)),
        ),
        titleTextStyle: sized.titleLarge,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.primary,
        actionTextColor: AppColors.accent,
        contentTextStyle: sized.bodyMedium?.copyWith(color: Colors.white),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
    );
  }
}

/// Returns the Campusly theme for the platform of [base].
ThemeData campuslyTheme(ThemeData base) =>
    AppTheme.light(platform: base.platform);
