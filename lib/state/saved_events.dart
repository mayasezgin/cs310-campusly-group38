import 'package:flutter/foundation.dart';

/// IDs of the events the student has bookmarked, shared through Provider so
/// every bookmark button and the Saved screen stay in sync.
///
/// Kept in memory for now; saving them on the device comes in the next step.
class SavedEvents extends ChangeNotifier {
  final Set<String> _savedIds = {};

  /// The saved event IDs (read-only).
  Set<String> get savedIds => Set.unmodifiable(_savedIds);

  bool isSaved(String eventId) => _savedIds.contains(eventId);

  void save(String eventId) {
    if (_savedIds.add(eventId)) {
      notifyListeners();
    }
  }

  void unsave(String eventId) {
    if (_savedIds.remove(eventId)) {
      notifyListeners();
    }
  }

  /// Saves the event if it isn't saved yet, otherwise removes it.
  void toggle(String eventId) =>
      isSaved(eventId) ? unsave(eventId) : save(eventId);
}
