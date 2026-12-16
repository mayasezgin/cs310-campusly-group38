import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/event.dart';
import '../services/preferences_service.dart';

/// The student's settings that are kept on the device, shared through
/// Provider: for now, the category last selected on the Events screen.
///
/// Stored separately from the saved event IDs.
class UserPreferences extends ChangeNotifier {
  /// Restores the settings stored by [preferences] and stores every change
  /// there. Without [preferences] (in tests, or when the device storage could
  /// not be opened) the settings are kept in memory only.
  UserPreferences({PreferencesService? preferences})
    : _preferences = preferences,
      _selectedEventCategory = preferences?.readSelectedEventCategory();

  final PreferencesService? _preferences;
  EventCategory? _selectedEventCategory;

  /// The category the Events screen filters by, or null for All Events.
  EventCategory? get selectedEventCategory => _selectedEventCategory;

  /// Selects [category], or All Events when it is null, and stores it. If the
  /// device storage fails, the selection still applies for this session.
  void selectEventCategory(EventCategory? category) {
    if (category == _selectedEventCategory) return;
    _selectedEventCategory = category;
    notifyListeners();
    unawaited(_preferences?.writeSelectedEventCategory(category));
  }
}
