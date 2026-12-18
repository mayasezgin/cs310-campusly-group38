import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';
import 'user_profile_repository.dart';

class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  UserProfile? _decode(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null) return null;

    final profile = UserProfile.fromMap(data);
    if (profile.uid != snapshot.id) {
      throw const FormatException('Invalid profile UID.');
    }
    return profile;
  }

  @override
  Future<UserProfile?> getProfile(String uid) async =>
      _decode(await _users.doc(uid).get());

  @override
  Stream<UserProfile?> watchProfile(String uid) =>
      _users.doc(uid).snapshots().map(_decode);

  @override
  Future<void> createProfile(UserProfile profile) async {
    final ref = _users.doc(profile.uid);

    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(ref);

      if (existing.exists) {
        throw StateError('User profile already exists.');
      }

      transaction.set(ref, profile.toMap());
    });
  }
}
