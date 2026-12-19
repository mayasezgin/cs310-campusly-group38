import 'package:flutter/material.dart';

import '../routes/app_tab.dart';

/// The Campusly bottom navigation bar, with one destination per [AppTab].
///
/// Its look comes from the theme's `navigationBarTheme`. Labels are 12 sp and
/// grow with the text size setting up to [maxLabelScale], like Flutter's own
/// [NavigationBar]. On a narrow screen they grow only as far as the longest
/// label still fits on one line, so larger text never wraps a label out of
/// the bar. Screen readers and the long-press tooltip always get the full
/// label.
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
    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: _largestFittingScale(context, constraints.maxWidth),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: [
            for (final tab in AppTab.values)
              NavigationDestination(
                icon: Icon(tab.icon),
                selectedIcon: Icon(tab.selectedIcon),
                label: tab.label,
              ),
          ],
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
