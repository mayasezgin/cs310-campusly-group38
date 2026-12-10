import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/event.dart';
import 'event_repository.dart';
import 'firestore_support.dart';

/// [EventRepository] backed by the Cloud Firestore `events` collection.
class FirestoreEventRepository implements EventRepository {
  FirestoreEventRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const collectionPath = 'events';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection(collectionPath);

  List<Event> _parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      parseDocuments(collectionPath, [
        for (final doc in snapshot.docs) (doc.id, doc.data()),
      ], Event.fromMap);

  @override
  Stream<List<Event>> watchEvents() =>
      guardFirestoreStream(_events.orderBy('startAt').snapshots().map(_parse));

  @override
  Stream<List<Event>> watchEventsByOwner(String ownerId) =>
      guardFirestoreStream(
        // Uses the (ownerId, startAt) index in firestore.indexes.json.
        _events
            .where('ownerId', isEqualTo: ownerId)
            .orderBy('startAt')
            .snapshots()
            .map(_parse),
      );

  @override
  Future<Event?> getEvent(String id) => guardFirestore(
    () async => parseDocument(await _events.doc(id).get(), Event.fromMap),
  );

  @override
  Future<String> createEvent(Event event) async {
    final ownerId = event.ownerId;
    if (ownerId == null || ownerId.isEmpty) {
      throw ArgumentError.value(
        ownerId,
        'event.ownerId',
        'must be the signed-in club UID',
      );
    }
    // A new document reference gets a Firestore-generated ID.
    final doc = _events.doc();
    await guardFirestore(
      () => doc.set({
        ...event.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
    return doc.id;
  }

  @override
  Future<void> updateEvent(Event event) {
    if (event.id.isEmpty) {
      throw ArgumentError.value(event.id, 'event.id', 'must not be empty');
    }
    // The owner and creation time are left out, so an update can never
    // transfer the event or rewrite its history.
    final data = event.toMap()
      ..remove('ownerId')
      ..remove('createdAt')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    return guardFirestore(() => _events.doc(event.id).update(data));
  }

  @override
  Future<void> deleteEvent(String id) =>
      guardFirestore(() => _events.doc(id).delete());
}
