import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/club_account.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Shared login state for the club screens, provided with Provider.
///
/// It listens to [AuthService.accountChanges], so every screen that watches
/// it updates right after login, sign-up or logout.
class ClubAuthProvider extends ChangeNotifier {
  ClubAuthProvider(this._service) {
    _account = _service.currentAccount;
    // Without a saved account we wait for the first event before showing the
    // login screen, so a signed-in club never sees it flash.
    _status = _account == null ? AuthStatus.unknown : AuthStatus.signedIn;
    _subscription = _service.accountChanges.listen(
      (account) {
        _account = account;
        _status = account == null ? AuthStatus.signedOut : AuthStatus.signedIn;
        notifyListeners();
      },
      onError: (Object _) {
        _account = null;
        _status = AuthStatus.signedOut;
        notifyListeners();
      },
    );
  }

  final AuthService _service;
  late final StreamSubscription<ClubAccount?> _subscription;

  ClubAccount? _account;
  AuthStatus _status = AuthStatus.unknown;
  bool _isBusy = false;

  ClubAccount? get account => _account;
  AuthStatus get status => _status;
  bool get isSignedIn => _status == AuthStatus.signedIn;

  /// True while a login, sign-up or logout request is running.
  bool get isBusy => _isBusy;

  /// Throws an [AuthException] with a readable message when it fails.
  Future<void> signIn({required String email, required String password}) =>
      _run(() => _service.signIn(email: email, password: password));

  /// Throws an [AuthException] with a readable message when it fails.
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
  }) => _run(
    () => _service.signUp(clubName: clubName, email: email, password: password),
  );

  Future<void> signOut() => _run(_service.signOut);

  Future<void> _run(Future<void> Function() action) async {
    _isBusy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
