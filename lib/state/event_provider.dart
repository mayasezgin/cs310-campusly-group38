import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/event.dart';
import '../repositories/data_exception.dart';
import '../repositories/event_repository.dart';

/// Shared campus events, provided with Provider.
///
/// Listens to every event in real time, past ones included, so the student
/// screens ([upcomingEvents]) and the Club Dashboard ([eventsOwnedBy]) read
/// from one source. Screens never talk to Firebase directly.
class EventProvider extends ChangeNotifier {
  EventProvider(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    _listen();
  }

  final EventRepository _repository;
  final DateTime Function() _clock;
  StreamSubscription<List<Event>>? _subscription;

  List<Event> _events = const [];
  bool _isLoading = true;
  String? _errorMessage;

  /// Every event, past and upcoming, ordered by start time.
  List<Event> get events => _events;

  /// Events that haven't ended yet, ordered by start time.
  List<Event> get upcomingEvents {
    final now = _clock();
    return List.unmodifiable(_events.where((e) => e.endAt.isAfter(now)));
  }

  /// Events owned by the club with Firebase UID [ownerId], past ones
  /// included, ordered by start time.
  List<Event> eventsOwnedBy(String ownerId) =>
      List.unmodifiable(_events.where((e) => e.ownerId == ownerId));

  /// The loaded event with [id], or null if there is none.
  Event? eventById(String id) {
    for (final event in _events) {
      if (event.id == id) return event;
    }
    return null;
  }

  /// True until the first result (or error) arrives, and again after [retry].
  bool get isLoading => _isLoading;

  /// A readable message when loading failed, otherwise null.
  String? get errorMessage => _errorMessage;

  bool get hasError => _errorMessage != null;

  /// True when loading finished without an error and there are no events.
  bool get isEmpty => !_isLoading && !hasError && _events.isEmpty;

  /// Starts listening again, for example after an error.
  void retry() {
    _listen();
    notifyListeners();
  }

  /// Publishes [event] for the club with Firebase UID [ownerId] (the signed-in
  /// club) and returns the new event's ID. The list updates by itself.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<String> createEvent(Event event, {required String ownerId}) async {
    if (ownerId.isEmpty) {
      throw ArgumentError.value(ownerId, 'ownerId', 'must not be empty');
    }
    return _repository.createEvent(event.copyWith(ownerId: ownerId));
  }

  /// Saves changes to one of the signed-in club's events.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> updateEvent(Event event) => _repository.updateEvent(event);

  /// Deletes one of the signed-in club's events.
  ///
  /// Throws a [DataException] with a readable message when it fails.
  Future<void> deleteEvent(String eventId) => _repository.deleteEvent(eventId);

  void _listen() {
    _subscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    _subscription = _repository.watchEvents().listen(
      (events) {
        _events = List.unmodifiable(
          [...events]..sort((a, b) => a.startAt.compareTo(b.startAt)),
        );
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = error is DataException
            ? error.message
            : 'Could not load events. Please try again.';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
