import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/menu.dart';
import 'firestore_support.dart';
import 'menu_repository.dart';

/// [MenuRepository] backed by the Cloud Firestore `menus` collection.
///
/// Menu document IDs are `yyyy-MM-dd` dates, which sort in date order, so
/// date ranges are queried by document ID. That avoids time zone problems
/// with the `date` timestamp and needs no extra index.
class FirestoreMenuRepository implements MenuRepository {
  FirestoreMenuRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const collectionPath = 'menus';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _menus =>
      _firestore.collection(collectionPath);

  Query<Map<String, dynamic>> _range(DateTime? from, DateTime? to) {
    Query<Map<String, dynamic>> query = _menus;
    if (from != null) {
      query = query.where(
        FieldPath.documentId,
        isGreaterThanOrEqualTo: Menu.idFor(from),
      );
    }
    if (to != null) {
      query = query.where(
        FieldPath.documentId,
        isLessThanOrEqualTo: Menu.idFor(to),
      );
    }
    return query;
  }

  List<Menu> _parse(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      parseDocuments(collectionPath, [
        for (final doc in snapshot.docs) (doc.id, doc.data()),
      ], Menu.fromMap)..sort((a, b) => a.date.compareTo(b.date));

  @override
  Stream<List<Menu>> watchMenus({DateTime? from, DateTime? to}) =>
      guardFirestoreStream(_range(from, to).snapshots().map(_parse));

  @override
  Future<Menu?> getMenuForDate(DateTime date) => guardFirestore(
    () async =>
        parseDocument(await _menus.doc(Menu.idFor(date)).get(), Menu.fromMap),
  );

  @override
  Future<List<Menu>> getMenusInRange(DateTime from, DateTime to) =>
      guardFirestore(() async => _parse(await _range(from, to).get()));
}
