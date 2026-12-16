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
      emailVerified: user.emailVerified,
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

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw _signedOut;
    try {
      // Firebase's verification email, in English.
      await _auth.setLanguageCode('en');
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(verificationEmailErrorMessage(e.code), code: e.code);
    }
  }

  @override
  Future<ClubAccount?> reloadAccount() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      // reload() replaces currentUser with the server's latest data.
      final reloaded = _auth.currentUser;
      if (reloaded != null && reloaded.emailVerified) {
        // The cached ID token still says email_verified: false, and the
        // Firestore rules read the token, so get a new one.
        await reloaded.getIdToken(true);
      }
      return _toAccount(_auth.currentUser);
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorMessage(e.code), code: e.code);
    }
  }

  static const _signedOut = AuthException(
    'You are not logged in. Please log in again.',
    code: 'no-current-user',
  );
}
