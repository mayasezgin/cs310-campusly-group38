import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/club_account.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  /// Waiting for the login state saved on the device.
  unknown,
  signedOut,

  /// Signed in, but the email address isn't verified yet, so the Club
  /// Dashboard stays locked.
  emailNotVerified,

  /// Signed in with a verified email address.
  signedIn,
}

/// Shared login state for the club screens, provided with Provider.
///
/// It listens to [AuthService.accountChanges], so every screen that watches
/// it updates right after login, sign-up or logout. A signed-in club whose
/// email isn't verified gets [AuthStatus.emailNotVerified] until
/// [checkEmailVerified] sees the verification.
class ClubAuthProvider extends ChangeNotifier {
  ClubAuthProvider(this._service, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    final account = _service.currentAccount;
    // Without a saved account we wait for the first event before showing the
    // login screen, so a signed-in club never sees it flash.
    if (account != null) _setAccount(account);
    _subscription = _service.accountChanges.listen(
      (account) {
        _setAccount(account);
        notifyListeners();
      },
      onError: (Object _) {
        _setAccount(null);
        notifyListeners();
      },
    );
  }

  /// How long a club waits before it can request another verification email.
  static const resendCooldown = Duration(seconds: 60);

  final AuthService _service;
  final DateTime Function() _clock;
  late final StreamSubscription<ClubAccount?> _subscription;

  ClubAccount? _account;
  AuthStatus _status = AuthStatus.unknown;
  bool _isBusy = false;

  // Verification emails of the signed-in account.
  bool _isSendingVerificationEmail = false;
  bool _verificationEmailSent = false;
  String? _verificationEmailError;
  DateTime? _cooldownStartedAt;
  Future<bool>? _verificationCheck;

  ClubAccount? get account => _account;
  AuthStatus get status => _status;

  /// True when a club with a verified email is signed in.
  bool get isSignedIn => _status == AuthStatus.signedIn;

  bool get canManageEvents => isSignedIn && _account?.isClub == true;

  bool get canPostCommunity => isSignedIn && _account?.isStudent == true;

  /// True when a club is signed in but has to verify its email first.
  bool get needsEmailVerification => _status == AuthStatus.emailNotVerified;

  /// True while a login, sign-up or logout request is running.
  bool get isBusy => _isBusy;

  /// True while a verification email is being sent.
  bool get isSendingVerificationEmail => _isSendingVerificationEmail;

  /// True while [checkEmailVerified] is running.
  bool get isCheckingEmailVerification => _verificationCheck != null;

  /// Whether a verification email was sent to the signed-in account during
  /// this session.
  bool get verificationEmailSent => _verificationEmailSent;

  /// Why the verification email sent after sign-up could not be sent, until
  /// one is sent successfully.
  String? get verificationEmailError => _verificationEmailError;

  /// How long until another verification email can be requested.
  Duration get resendCooldownRemaining {
    final startedAt = _cooldownStartedAt;
    if (startedAt == null) return Duration.zero;
    final remaining = resendCooldown - _clock().difference(startedAt);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Whether [resendVerificationEmail] would send an email right now.
  bool get canResendVerificationEmail =>
      needsEmailVerification &&
      !_isSendingVerificationEmail &&
      resendCooldownRemaining == Duration.zero;

  /// Throws an [AuthException] with a readable message when it fails.
  Future<void> signIn({required String email, required String password}) =>
      _run(() async {
        await _service.signIn(email: email, password: password);
        _setAccount(_service.currentAccount);
      });

  /// Creates the account and sends it a verification email.
  ///
  /// Throws an [AuthException] with a readable message when the account
  /// can't be created. Once it exists, a failed email doesn't throw (so the
  /// club never signs up twice): [verificationEmailError] explains it, and
  /// [resendVerificationEmail] tries again.
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
    UserRole role = UserRole.club,
  }) => _run(() async {
    await _service.signUp(
      clubName: clubName,
      email: email,
      password: password,
      role: role,
    );
    // Don't wait for the stream, so the email below belongs to this account.
    _setAccount(_service.currentAccount);
    try {
      await _sendVerificationEmail();
    } on AuthException catch (e) {
      _verificationEmailError = e.message;
    }
  });

  Future<void> completeProfile({
    required String name,
    required UserRole role,
  }) => _run(() async {
    await _service.completeProfile(name: name, role: role);
    _setAccount(_service.currentAccount);
  });

  Future<void> signOut() => _run(_service.signOut);

  /// Sends a new verification email to the signed-in club. Returns false,
  /// without sending, while an email is being sent or during the
  /// [resendCooldown].
  ///
  /// Throws an [AuthException] with a readable message when it fails. When
  /// Firebase limits requests, the cooldown starts as well.
  Future<bool> resendVerificationEmail() async {
    if (!canResendVerificationEmail) return false;
    _isSendingVerificationEmail = true;
    notifyListeners();
    try {
      await _sendVerificationEmail();
      return true;
    } finally {
      _isSendingVerificationEmail = false;
      notifyListeners();
    }
  }

  /// Reloads the account to see whether the club has opened the link in the
  /// verification email. Returns true once the email is verified; the
  /// status then becomes [AuthStatus.signedIn], which opens the dashboard.
  ///
  /// A call made while a check is running gets that check's result, so a tap
  /// and a return to the app never send two requests.
  ///
  /// Throws an [AuthException] with a readable message when it fails.
  Future<bool> checkEmailVerified() {
    final running = _verificationCheck;
    if (running != null) return running;
    final check = _reloadVerification().whenComplete(() {
      _verificationCheck = null;
      notifyListeners();
    });
    _verificationCheck = check;
    notifyListeners();
    return check;
  }

  Future<bool> _reloadVerification() async {
    final uid = _account?.uid;
    if (uid == null) return false;
    final account = await _service.reloadAccount();
    // The club logged out (or another club logged in) meanwhile.
    if (_account?.uid != uid) return false;
    _setAccount(account);
    return account?.emailVerified ?? false;
  }

  Future<void> _sendVerificationEmail() async {
    final uid = _account?.uid;
    try {
      await _service.sendEmailVerification();
    } on AuthException catch (e) {
      if (e.code == AuthException.tooManyRequests && _account?.uid == uid) {
        _cooldownStartedAt = _clock();
      }
      rethrow;
    }
    if (_account?.uid != uid) return;
    _cooldownStartedAt = _clock();
    _verificationEmailSent = true;
    _verificationEmailError = null;
  }

  void _setAccount(ClubAccount? account) {
    final previous = _account;
    if (account?.uid != previous?.uid) {
      // Another account (or none): its verification emails start fresh.
      _verificationEmailSent = false;
      _verificationEmailError = null;
      _cooldownStartedAt = null;
    } else if (account != null &&
        previous != null &&
        previous.emailVerified &&
        !account.emailVerified) {
      // An older update that arrives after the reload must not lock the
      // dashboard again: a verified email stays verified.
      account = ClubAccount(
        uid: account.uid,
        email: account.email,
        clubName: account.clubName,
        emailVerified: true,
        role: account.role,
      );
    }
    _account = account;
    _status = switch (account) {
      null => AuthStatus.signedOut,
      ClubAccount(emailVerified: true) => AuthStatus.signedIn,
      _ => AuthStatus.emailNotVerified,
    };
  }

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

  bool _isDisposed = false;

  // A request can finish after the provider is gone, for example when the
  // app closes during a check.
  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
