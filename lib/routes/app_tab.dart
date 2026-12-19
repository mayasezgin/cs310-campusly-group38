import 'package:flutter/material.dart';

/// The bottom navigation tabs, in the order they appear.
///
/// Use `AppTab.events.index` and so on instead of raw numbers, so the tab
/// bar, the screens and every shortcut that switches tabs stay in step.
enum AppTab {
  home('Home', Icons.home_outlined, Icons.home),
  events('Events', Icons.event_outlined, Icons.event),
  community('Community', Icons.groups_outlined, Icons.groups),
  dining('Dining', Icons.restaurant_menu, Icons.restaurant_menu),
  profile('Profile', Icons.person_outline, Icons.person);

  const AppTab(this.label, this.icon, this.selectedIcon);

  /// Text under the icon, also read by screen readers.
  final String label;

  final IconData icon;

  /// Icon while the tab is selected.
  final IconData selectedIcon;
}
