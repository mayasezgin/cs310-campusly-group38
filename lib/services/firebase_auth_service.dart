import 'package:firebase_auth/firebase_auth.dart';

import '../models/club_account.dart';
import 'auth_service.dart';

/// [AuthService] backed by Firebase Authentication (email and password).
///
/// Firebase keeps the user signed in on the device, so a club that reopens
/// the app is still logged in.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static ClubAccount? _toAccount(User? user) {
    if (user == null) return null;
    final name = user.displayName?.trim() ?? '';
    return ClubAccount(
      uid: user.uid,
      email: user.email ?? '',
      clubName: name.isEmpty ? 'Your Club' : name,
    );
  }

  @override
  Stream<ClubAccount?> get accountChanges =>
      _auth.userChanges().map(_toAccount);

  @override
  ClubAccount? get currentAccount => _toAccount(_auth.currentUser);

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorMessage(e.code));
    }
  }

  @override
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      // The club name is saved as the account's display name.
      await credential.user?.updateDisplayName(clubName.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorMessage(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
