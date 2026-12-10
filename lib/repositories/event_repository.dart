import '../models/event.dart';

/// Reads and writes campus events.
///
/// The app uses [FirestoreEventRepository]; tests can pass an in-memory fake.
/// Failures are reported as [DataException]s.
abstract class EventRepository {
  /// Every event, past and upcoming, ordered by start time. Emits again
  /// whenever an event is added, changed or deleted.
  Stream<List<Event>> watchEvents();

  /// The events owned by the club with Firebase UID [ownerId], ordered by
  /// start time, in real time.
  Stream<List<Event>> watchEventsByOwner(String ownerId);

  /// The event with [id], or null if it doesn't exist.
  Future<Event?> getEvent(String id);

  /// Saves a new event and returns its Firestore-generated ID.
  ///
  /// [Event.id] is ignored. [Event.ownerId] must be the signed-in club's
  /// UID; the security rules reject any other owner.
  Future<String> createEvent(Event event);

  /// Saves changes to the existing event with [Event.id]. The owner and
  /// creation time are never changed.
  Future<void> updateEvent(Event event);

  Future<void> deleteEvent(String id);
}
