import '../models/showcase.dart';

/// Reads and writes Student Showcase posts.
///
/// The app uses [FirestoreShowcaseRepository]; tests can pass an in-memory
/// fake. Failures are reported as [DataException]s. Screens use
/// [ShowcaseProvider] instead of calling this directly.
abstract class ShowcaseRepository {
  /// Every showcase, newest first. Emits again whenever a showcase is added,
  /// changed or deleted.
  Stream<List<Showcase>> watchShowcases();

  /// The showcase with [id], or null if it doesn't exist.
  Future<Showcase?> getShowcase(String id);

  /// Saves a new showcase and returns its Firestore-generated ID.
  ///
  /// [Showcase.id] is ignored and the server sets both timestamps.
  /// [Showcase.authorId] must be the signed-in student's UID and
  /// [Showcase.authorName] their profile name; the security rules reject
  /// anything else.
  Future<String> createShowcase(Showcase showcase);

  /// Saves changes to the existing showcase with [Showcase.id]. The author
  /// and creation time are never changed.
  Future<void> updateShowcase(Showcase showcase);

  Future<void> deleteShowcase(String id);
}
