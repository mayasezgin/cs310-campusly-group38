import 'package:flutter/material.dart';

import '../routes/app_tab.dart';
import '../theme/app_motion.dart';
import '../theme/app_sizes.dart';

/// The Campusly bottom navigation bar, with one destination per [AppTab].
///
/// Its look comes from the theme's `navigationBarTheme`. Labels are 12 sp and
/// grow with the text size setting up to [maxLabelScale], like Flutter's own
/// [NavigationBar]. On a narrow screen they grow only as far as the longest
/// label still fits on one line, so larger text never wraps a label out of
/// the bar. Screen readers and the long-press tooltip always get the full
/// label.
///
/// A hairline divider sits on its top edge, inside its height. Selecting a
/// tab uses Flutter's own indicator animation, shortened to
/// [AppMotion.medium]; the icon color and the label's weight and color ease
/// over the same moment instead of switching at once. With reduced motion
/// the indicator, icon and label change at once.
class CampuslyNavigationBar extends StatelessWidget {
  const CampuslyNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// The largest label text scale, the same cap [NavigationBar] uses.
  static const maxLabelScale = 1.3;

  /// Room kept free on each side of a label.
  static const _labelMargin = 2.0;

  @override
  Widget build(BuildContext context) {
    final theme = NavigationBarTheme.of(context);
    TextStyle labelStyle(bool selected) =>
        theme.labelTextStyle?.resolve({if (selected) WidgetState.selected}) ??
        const TextStyle();

    return DecoratedBox(
      // Painted over the bar's top edge, so the bar keeps its height.
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(border: Border(top: AppBorders.hairline)),
      child: LayoutBuilder(
        builder: (context, constraints) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: _largestFittingScale(context, constraints.maxWidth),
          child: NavigationBarTheme(
            // The labels take the theme's style from the animated default
            // text style around each destination instead, so their weight
            // and color ease in rather than switch.
            data: theme.copyWith(
              labelTextStyle: const WidgetStatePropertyAll(TextStyle()),
            ),
            child: NavigationBar(
              // Flutter's own indicator animation, shortened from 500 ms.
              animationDuration: AppMotion.of(context, AppMotion.medium),
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              destinations: [
                for (final tab in AppTab.values)
                  AnimatedDefaultTextStyle(
                    style: labelStyle(tab.index == selectedIndex),
                    duration: AppMotion.of(context, AppMotion.short),
                    curve: AppMotion.curve,
                    child: NavigationDestination(
                      icon: _NavigationIcon(tab.icon),
                      selectedIcon: _NavigationIcon(tab.selectedIcon),
                      label: tab.label,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The largest text scale, from 1 to [maxLabelScale], at which every
  /// label, in its selected (bold) style, fits on one line in its share of
  /// [barWidth]. It is never below 1, so labels keep their 12 sp size.
  double _largestFittingScale(BuildContext context, double barWidth) {
    final padding = MediaQuery.paddingOf(context);
    final slotWidth =
        (barWidth - padding.left - padding.right) / AppTab.values.length -
        2 * _labelMargin;
    final style = DefaultTextStyle.of(context).style.merge(
      NavigationBarTheme.of(
        context,
      ).labelTextStyle?.resolve({WidgetState.selected}),
    );

    var widest = 0.0;
    for (final tab in AppTab.values) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: TextScaler.noScaling,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    if (widest <= 0 || slotWidth <= 0) return maxLabelScale;
    return (slotWidth / widest).clamp(1.0, maxLabelScale);
  }
}

/// A destination's icon, easing to the color the bar gives it: the selected
/// icon turns lime as the indicator grows, and the old one fades to muted.
///
/// The bar swaps between the destination's two icons in place, so this
/// widget keeps its state across the swap and animates from the old color.
class _NavigationIcon extends StatelessWidget {
  const _NavigationIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: IconTheme.of(context).color),
      duration: AppMotion.of(context, AppMotion.medium),
      curve: AppMotion.curve,
      builder: (context, color, _) => Icon(icon, color: color),
    );
  }
}
