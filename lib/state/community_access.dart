import 'package:flutter/foundation.dart';

import '../models/club_account.dart';
import '../repositories/data_exception.dart';
import '../repositories/firestore_support.dart';

/// Why [account] can't post Community content, or null if it can.
///
/// Matches `isVerifiedStudent()` in firestore.rules: a signed-in student
/// account with a verified email. Clubs, accounts without a profile and
/// signed-out users can browse but not post.
DataException? communityAccessError(ClubAccount? account) {
  if (account == null) {
    return const DataException(
      'Log in with a student account to continue.',
      code: 'unauthenticated',
    );
  }
  if (!account.isStudent) {
    return const DataException(
      'Only student accounts can use this feature.',
      code: 'permission-denied',
    );
  }
  if (!account.emailVerified) {
    return const DataException(
      'Verify your email address to continue.',
      code: 'permission-denied',
    );
  }
  return null;
}

/// Thrown when someone other than the owner tries to change a post.
DataException notOwnerError() => DataException(
  dataErrorMessage('permission-denied'),
  code: 'permission-denied',
);

/// Thrown when input breaks a limit from firestore.rules, before anything is
/// sent to Firestore.
DataException invalidInputError(String message) =>
    DataException(message, code: 'invalid-argument');

/// Orders by [a] and [b] newest first. A null time (a write still pending on
/// this device) counts as the newest.
int compareNewestFirst(DateTime? a, DateTime? b) {
  if (a == null) return b == null ? 0 : -1;
  if (b == null) return 1;
  return b.compareTo(a);
}

/// The signed-in account, for the Community providers.
///
/// `communityProviders()` calls [updateAccount] whenever [ClubAuthProvider]
/// changes, so the providers always know who is signed in.
mixin CommunityAccountAware on ChangeNotifier {
  ClubAccount? _account;

  /// The signed-in account, or null when signed out.
  ClubAccount? get account => _account;

  /// The signed-in account's Firebase UID, or null when signed out.
  String? get currentUserId => _account?.uid;

  /// Whether the signed-in account can post, edit its own posts and send or
  /// answer requests: a student with a verified email.
  bool get canPost => communityAccessError(_account) == null;

  /// Why the signed-in account can't post (for example "Only student
  /// accounts can use this feature."), or null if it can.
  String? get postBlockedReason => communityAccessError(_account)?.message;

  /// Called with the signed-in account whenever the login state changes.
  /// Notifies listeners only when something relevant changed.
  void updateAccount(ClubAccount? account) {
    final previous = _account;
    if (_sameAccess(previous, account)) {
      _account = account;
      return;
    }
    _account = account;
    onAccountChanged(previous);
    notifyListeners();
  }

  /// Runs after the account changed, before listeners are notified.
  @protected
  void onAccountChanged(ClubAccount? previous) {}

  /// The signed-in account if it can post, otherwise throws a
  /// [DataException] with a readable message.
  @protected
  ClubAccount requirePoster() {
    final error = communityAccessError(_account);
    if (error != null) throw error;
    return _account!;
  }

  static bool _sameAccess(ClubAccount? a, ClubAccount? b) =>
      a?.uid == b?.uid &&
      a?.role == b?.role &&
      a?.emailVerified == b?.emailVerified &&
      a?.name == b?.name;
}
