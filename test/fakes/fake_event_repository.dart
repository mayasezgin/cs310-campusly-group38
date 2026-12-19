import 'dart:async';

import 'package:campusly/models/event.dart';
import 'package:campusly/repositories/data_exception.dart';
import 'package:campusly/repositories/event_repository.dart';

/// In-memory [EventRepository] for tests, so they don't need Firebase.
///
/// Its streams emit the current events on listen and again after every
/// change, like Firestore snapshots.
class FakeEventRepository implements EventRepository {
  FakeEventRepository([Iterable<Event> events = const []]) {
    for (final event in events) {
      _events[event.id] = event;
    }
  }

  final _events = <String, Event>{};
  final _changes = StreamController<void>.broadcast();
  Object? _error;
  int _nextId = 1;

  /// How many times a stream was listened to.
  int watchCount = 0;

  /// Makes the open streams, and new ones until [recover], fail with [error].
  void failWith(Object error) {
    _error = error;
    _changes.add(null);
  }

  void recover() => _error = null;

  List<Event> get _sorted =>
      _events.values.toList()..sort((a, b) => a.startAt.compareTo(b.startAt));

  Stream<List<Event>> _watch(bool Function(Event) include) async* {
    watchCount++;
    if (_error != null) throw _error!;
    yield _sorted.where(include).toList();
    await for (final _ in _changes.stream) {
      if (_error != null) throw _error!;
      yield _sorted.where(include).toList();
    }
  }

  @override
  Stream<List<Event>> watchEvents() => _watch((_) => true);

  @override
  Stream<List<Event>> watchEventsByOwner(String ownerId) =>
      _watch((event) => event.ownerId == ownerId);

  @override
  Future<Event?> getEvent(String id) async => _events[id];

  @override
  Future<String> createEvent(Event event) async {
    final id = 'generated-${_nextId++}';
    final now = DateTime.now();
    _events[id] = event.copyWith(id: id, createdAt: now, updatedAt: now);
    _changes.add(null);
    return id;
  }

  @override
  Future<void> updateEvent(Event event) async {
    final existing = _events[event.id];
    if (existing == null) {
      throw const DataException('This item no longer exists.');
    }
    _events[event.id] = Event(
      id: event.id,
      title: event.title,
      description: event.description,
      startAt: event.startAt,
      endAt: event.endAt,
      location: event.location,
      category: event.category,
      organizerName: event.organizerName,
      imagePathOrUrl: event.imagePathOrUrl,
      imageUrl: event.imageUrl,
      // Like Firestore, the owner and creation time never change.
      ownerId: existing.ownerId,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteEvent(String id) async {
    _events.remove(id);
    _changes.add(null);
  }
}
