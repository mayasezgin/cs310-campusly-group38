import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// Pill-shaped filter chip in a Campusly [tone].
///
/// Unselected it shows the tone's soft background; selected it fills with
/// the tone's text color and shows white text. Use
/// `AppColors.eventCategory(category)` for an event category filter.
class CampuslyChip extends StatelessWidget {
  const CampuslyChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.tone = AppColors.neutralTone,
    this.icon,
  });

  final String label;
  final bool selected;

  /// Called with the new selection. Null disables the chip.
  final ValueChanged<bool>? onSelected;

  final CategoryTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : tone.foreground;
    final isWhite = tone.background == AppColors.surface;

    return ChoiceChip(
      label: Text(label),
      avatar: icon == null
          ? null
          : Icon(icon, size: AppIconSize.sm, color: foreground),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      backgroundColor: tone.background,
      selectedColor: tone.foreground,
      // A white chip needs an outline to stand out from the page.
      side: isWhite && !selected ? AppBorders.hairline : BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: foreground,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
    );
  }
}
