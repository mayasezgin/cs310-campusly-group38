import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/preferences_service.dart';

/// IDs of the events the student has bookmarked, shared through Provider so
/// every bookmark button and the Saved screen stay in sync.
///
/// Only the IDs are stored on the device; the events themselves always come
/// from Firestore through EventProvider. An ID is removed only when the
/// student removes the bookmark, never because an event is missing or failed
/// to load, so saved events come back once they load again.
class SavedEvents extends ChangeNotifier {
  /// Restores the IDs stored by [preferences] and stores every change there.
  /// Without [preferences] (in tests, or when the device storage could not be
  /// opened) the IDs are kept in memory only.
  SavedEvents({PreferencesService? preferences}) : _preferences = preferences {
    if (preferences != null) {
      _savedIds.addAll(preferences.readSavedEventIds());
    }
  }

  final PreferencesService? _preferences;
  final Set<String> _savedIds = {};

  /// The saved event IDs (read-only).
  Set<String> get savedIds => Set.unmodifiable(_savedIds);

  bool isSaved(String eventId) => _savedIds.contains(eventId);

  void save(String eventId) {
    if (_savedIds.add(eventId)) {
      notifyListeners();
      _store();
    }
  }

  void unsave(String eventId) {
    if (_savedIds.remove(eventId)) {
      notifyListeners();
      _store();
    }
  }

  /// Saves the event if it isn't saved yet, otherwise removes it.
  void toggle(String eventId) =>
      isSaved(eventId) ? unsave(eventId) : save(eventId);

  /// Stores all saved IDs. If the device storage fails, the change still
  /// applies for this session (the service logs the error), and the next
  /// change stores the full set again.
  void _store() {
    unawaited(_preferences?.writeSavedEventIds(_savedIds));
  }
}
