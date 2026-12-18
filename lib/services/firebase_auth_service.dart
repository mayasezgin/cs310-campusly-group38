import 'package:firebase_auth/firebase_auth.dart';

import '../models/club_account.dart';
import '../models/user_profile.dart';
import '../repositories/firestore_user_profile_repository.dart';
import '../repositories/user_profile_repository.dart';
import 'auth_service.dart';

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, UserProfileRepository? profiles})
    : _auth = auth ?? FirebaseAuth.instance,
      _profiles = profiles ?? FirestoreUserProfileRepository();

  final FirebaseAuth _auth;
  final UserProfileRepository _profiles;

  ClubAccount? _account;
  int _profileGeneration = 0;

  ClubAccount _toAccount(User user, UserProfile? profile) {
    final displayName = user.displayName?.trim() ?? '';

    return ClubAccount(
      uid: user.uid,
      email: user.email ?? '',
      clubName:
          profile?.name ?? (displayName.isEmpty ? 'Your Account' : displayName),
      emailVerified: user.emailVerified,
      role: profile?.role,
    );
  }

  Future<ClubAccount?> _loadAccount(User? user) async {
    if (user == null) {
      if (_auth.currentUser == null) _account = null;
      return currentAccount;
    }

    final generation = _profileGeneration;
    final profile = await _readProfile(user.uid);
    final current = _auth.currentUser;

    if (current == null ||
        current.uid != user.uid ||
        generation != _profileGeneration) {
      return currentAccount;
    }

    return _account = _toAccount(current, profile);
  }

  /// Reads the profile of [uid]. A malformed users/{uid} document, for
  /// example one added by hand in the Firebase Console with a wrong field,
  /// becomes an [AuthException] that the login and verification screens can
  /// show, instead of an unhandled FormatException.
  Future<UserProfile?> _readProfile(String uid) async {
    try {
      return await _profiles.getProfile(uid);
    } on FormatException {
      throw const AuthException(
        'Your account profile could not be read. '
        'Please contact the Campusly team.',
        code: AuthException.invalidProfile,
      );
    }
  }

  @override
  Stream<ClubAccount?> get accountChanges =>
      _auth.userChanges().asyncMap(_loadAccount);

  @override
  ClubAccount? get currentAccount =>
      _account?.uid == _auth.currentUser?.uid ? _account : null;

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await _loadAccount(credential.user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorMessage(e.code), code: e.code);
    } on FirebaseException {
      throw const AuthException('Could not load your profile.');
    }
  }

  @override
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
    UserRole role = UserRole.club,
  }) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorMessage(e.code), code: e.code);
    }

    try {
      await completeProfile(name: clubName, role: role);
    } on AuthException {
      throw const AuthException(
        'Account created, but profile setup failed. '
        'Log in again to complete your profile.',
      );
    }
  }

  @override
  Future<void> completeProfile({
    required String name,
    required UserRole role,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw _signedOut;

    final profile = UserProfile(uid: user.uid, name: name.trim(), role: role);

    try {
      await user.updateDisplayName(profile.name);
      await _profiles.createProfile(profile);

      _profileGeneration++;

      final current = _auth.currentUser;
      if (current?.uid == user.uid) {
        _account = _toAccount(current!, profile);
      }
    } on FirebaseException {
      throw const AuthException('Could not complete your profile.');
    } on StateError {
      throw const AuthException('A profile already exists.');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _profileGeneration++;
    _account = null;
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) throw _signedOut;

    try {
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
      final reloaded = _auth.currentUser;

      if (reloaded != null && reloaded.emailVerified) {
        await reloaded.getIdToken(true);
      }

      return await _loadAccount(reloaded);
    } on FirebaseAuthException catch (e) {
      throw AuthException(authErrorMessage(e.code), code: e.code);
    } on FirebaseException {
      throw const AuthException('Could not reload your profile.');
    }
  }

  static const _signedOut = AuthException(
    'You are not logged in. Please log in again.',
    code: 'no-current-user',
  );
}
