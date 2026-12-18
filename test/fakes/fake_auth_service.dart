import 'dart:async';

import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/user_profile.dart';
import 'package:campusly/services/auth_service.dart';

/// In-memory [AuthService] for tests, so they don't need Firebase.
///
/// Like Firebase, the signed-in account is a copy: opening a verification
/// link ([verifyEmail]) changes the account on the "server", and the app sees
/// it only after [reloadAccount] or the next login.
class FakeAuthService implements AuthService {
  FakeAuthService({ClubAccount? signedIn}) : _current = signedIn {
    if (signedIn != null) addAccount(signedIn, 'secret123');
  }

  final _controller = StreamController<ClubAccount?>.broadcast();
  final _passwords = <String, String>{};
  final _accounts = <String, ClubAccount>{};
  ClubAccount? _current;

  /// How many accounts [signUp] created.
  int signUpCount = 0;

  /// The addresses verification emails were sent to, in order.
  final sentVerificationEmails = <String>[];

  /// When set, sending a verification email throws it.
  AuthException? sendVerificationError;

  /// When set, [reloadAccount] throws it.
  AuthException? reloadError;

  /// When set, [reloadAccount] waits for it, so a test can make it slow.
  Completer<void>? reloadGate;

  /// How many times [reloadAccount] was called.
  int reloadCount = 0;

  /// How many times the ID token was refreshed after a verification.
  int tokenRefreshCount = 0;

  /// Adds an existing account that can log in.
  void addAccount(ClubAccount account, String password) {
    _accounts[account.email] = account;
    _passwords[account.email] = password;
  }

  /// Opens the verification link sent to [email], like the club does in its
  /// email app.
  void verifyEmail(String email) {
    final account = _accounts[email]!;
    _accounts[email] = _withVerified(account);
  }

  static ClubAccount _withVerified(ClubAccount account) => ClubAccount(
    uid: account.uid,
    email: account.email,
    clubName: account.clubName,
    emailVerified: true,
    role: account.role,
  );

  @override
  Stream<ClubAccount?> get accountChanges async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  ClubAccount? get currentAccount => _current;

  /// Sends [account] to the listeners without changing the signed-in
  /// account, like a Firebase update that arrives late.
  void sendLateAccountEvent(ClubAccount? account) => _controller.add(account);

  void _emit(ClubAccount? account) {
    _current = account;
    _controller.add(account);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final account = _accounts[email.trim()];
    if (account == null || _passwords[account.email] != password) {
      throw AuthException(authErrorMessage('invalid-credential'));
    }
    _emit(account);
  }

  @override
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
    UserRole role = UserRole.club,
  }) async {
    if (_passwords.containsKey(email.trim())) {
      throw AuthException(authErrorMessage('email-already-in-use'));
    }
    signUpCount++;
    final account = ClubAccount(
      uid: 'uid-${_accounts.length + 1}',
      email: email.trim(),
      clubName: clubName.trim(),
      emailVerified: false,
      role: role,
    );
    addAccount(account, password);
    _emit(account);
  }

  @override
  Future<void> completeProfile({
    required String name,
    required UserRole role,
  }) async {
    final current = _current;
    if (current == null || !current.needsProfile) {
      throw const AuthException('Cannot complete profile.');
    }

    final updated = ClubAccount(
      uid: current.uid,
      email: current.email,
      clubName: name,
      emailVerified: current.emailVerified,
      role: role,
    );

    _accounts[current.email] = updated;
    _emit(updated);
  }

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> sendEmailVerification() async {
    final account = _current;
    if (account == null) throw const AuthException('Not signed in.');
    final error = sendVerificationError;
    if (error != null) throw error;
    sentVerificationEmails.add(account.email);
  }

  @override
  Future<ClubAccount?> reloadAccount() async {
    reloadCount++;
    await reloadGate?.future;
    final error = reloadError;
    if (error != null) throw error;
    final current = _current;
    if (current == null) return null;
    final latest = _accounts[current.email]!;
    if (latest.emailVerified && !current.emailVerified) {
      // Like getIdToken(true), which also notifies the account listeners.
      tokenRefreshCount++;
      _emit(latest);
    }
    return _current;
  }
}
