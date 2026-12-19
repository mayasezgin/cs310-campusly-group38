import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';

/// White rounded card with a hairline border: the standard Campusly surface
/// for grouping content.
///
/// With [onTap] the whole card is a button with an ink ripple.
class CampuslyCard extends StatelessWidget {
  const CampuslyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color = AppColors.surface,
    this.bordered = true,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Fill color. Use a category color, such as [AppColors.dining], for a
  /// tinted card; those usually look best with [bordered] off.
  final Color color;

  /// Whether to draw the hairline border.
  final bool bordered;

  final VoidCallback? onTap;

  static const _radius = BorderRadius.all(Radius.circular(AppRadius.card));

  @override
  Widget build(BuildContext context) {
    final side = bordered ? AppBorders.hairline : BorderSide.none;

    if (onTap == null) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          border: Border.fromBorderSide(side),
          borderRadius: _radius,
        ),
        child: child,
      );
    }

    return Material(
      color: color,
      shape: RoundedRectangleBorder(borderRadius: _radius, side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
