import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/preferences_service.dart';

/// IDs of the events the student has bookmarked, shared through Provider so
/// every bookmark button and the Saved screen stay in sync.
///
/// Every account has its own list, and so does a guest: after a logout the
/// next user of the device doesn't see the previous user's bookmarks, and
/// they are back when that user logs in again. See [updateAccount].
///
/// Only the IDs are stored on the device; the events themselves always come
/// from Firestore through EventProvider. An ID is removed only when the
/// student removes the bookmark, never because an event is missing or failed
/// to load, so saved events come back once they load again.
class SavedEvents extends ChangeNotifier {
  /// Restores the guest's IDs stored by [preferences] and stores every change
  /// there. Without [preferences] (in tests, or when the device storage could
  /// not be opened) the IDs are kept in memory only.
  SavedEvents({PreferencesService? preferences}) : _preferences = preferences {
    if (preferences != null) {
      _savedIds.addAll(preferences.readSavedEventIds());
    }
  }

  final PreferencesService? _preferences;
  final Set<String> _savedIds = {};

  /// The account the current list belongs to, or null for a guest.
  String? _uid;

  // The lists of the other accounts used in this session, so they survive a
  // logout even when the device storage fails.
  final _otherLists = <String?, Set<String>>{};

  /// The saved event IDs (read-only).
  Set<String> get savedIds => Set.unmodifiable(_savedIds);

  /// Switches to the list of the account [uid], or the guest's when it is
  /// null. main.dart calls it whenever the login state changes.
  void updateAccount(String? uid) {
    if (uid == _uid) return;
    _otherLists[_uid] = {..._savedIds};
    _uid = uid;
    _savedIds
      ..clear()
      ..addAll(
        _otherLists[uid] ?? _preferences?.readSavedEventIds(uid: uid) ?? {},
      );
    notifyListeners();
  }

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
    unawaited(_preferences?.writeSavedEventIds(_savedIds, uid: _uid));
  }
}
