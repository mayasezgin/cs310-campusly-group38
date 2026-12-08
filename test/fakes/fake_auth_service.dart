import 'dart:async';

import 'package:campusly/models/club_account.dart';
import 'package:campusly/services/auth_service.dart';

/// In-memory [AuthService] for tests, so they don't need Firebase.
class FakeAuthService implements AuthService {
  FakeAuthService({ClubAccount? signedIn}) : _current = signedIn {
    if (signedIn != null) _passwords[signedIn.email] = 'secret123';
  }

  final _controller = StreamController<ClubAccount?>.broadcast();
  final _passwords = <String, String>{};
  final _accounts = <String, ClubAccount>{};
  ClubAccount? _current;

  /// Adds an existing account that can log in.
  void addAccount(ClubAccount account, String password) {
    _accounts[account.email] = account;
    _passwords[account.email] = password;
  }

  @override
  Stream<ClubAccount?> get accountChanges async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  ClubAccount? get currentAccount => _current;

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
  }) async {
    if (_passwords.containsKey(email.trim())) {
      throw AuthException(authErrorMessage('email-already-in-use'));
    }
    final account = ClubAccount(
      uid: 'uid-${_accounts.length + 1}',
      email: email.trim(),
      clubName: clubName.trim(),
    );
    addAccount(account, password);
    _emit(account);
  }

  @override
  Future<void> signOut() async => _emit(null);
}
