import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/showcase.dart';
import 'cached_showcase_source.dart';
import 'firestore_support.dart';
import 'showcase_repository.dart';

/// [ShowcaseRepository] backed by the Cloud Firestore `showcases`
/// collection.
class FirestoreShowcaseRepository
    implements ShowcaseRepository, CacheAwareShowcaseSource {
  FirestoreShowcaseRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const collectionPath = 'showcases';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _showcases =>
      _firestore.collection(collectionPath);

  List<Showcase> _parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      parseDocuments(collectionPath, [
        for (final doc in snapshot.docs) (doc.id, doc.data()),
      ], Showcase.fromMap);

  @override
  Stream<List<Showcase>> watchShowcases() => guardFirestoreStream(
    _showcases.orderBy('createdAt', descending: true).snapshots().map(_parse),
  );

  /// Includes metadata-only updates so the stale-data banner can disappear
  /// when Firestore reconnects, even if the documents themselves are unchanged.
  @override
  Stream<CachedShowcaseList> watchShowcasesWithCache() => guardFirestoreStream(
    _showcases
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map(
          (snapshot) => CachedShowcaseList(
            _parse(snapshot),
            isFromCache: snapshot.metadata.isFromCache,
          ),
        ),
  );

  @override
  Future<Showcase?> getShowcase(String id) => guardFirestore(
    () async => parseDocument(await _showcases.doc(id).get(), Showcase.fromMap),
  );

  @override
  Future<String> createShowcase(Showcase showcase) async {
    if (showcase.authorId.isEmpty) {
      throw ArgumentError.value(
        showcase.authorId,
        'showcase.authorId',
        'must be the signed-in student UID',
      );
    }
    final doc = _showcases.doc();
    await guardFirestore(
      () => doc.set({
        ...showcase.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
    return doc.id;
  }

  @override
  Future<void> updateShowcase(Showcase showcase) {
    if (showcase.id.isEmpty) {
      throw ArgumentError.value(
        showcase.id,
        'showcase.id',
        'must not be empty',
      );
    }
    // The author and creation time are left out, so an update can never
    // transfer the showcase or rewrite its history.
    final data = showcase.toMap()
      ..remove('authorId')
      ..remove('authorName')
      ..remove('createdAt')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    return guardFirestore(() => _showcases.doc(showcase.id).update(data));
  }

  @override
  Future<void> deleteShowcase(String id) =>
      guardFirestore(() => _showcases.doc(id).delete());
}
