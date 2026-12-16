import '../models/club_account.dart';

/// Sign-up, login, logout and email verification for club accounts.
///
/// The app uses [FirebaseAuthService]; tests can pass a fake instead.
abstract class AuthService {
  /// Emits the signed-in account, or null after logout. Also emits when the
  /// account's profile (for example the club name) changes.
  Stream<ClubAccount?> get accountChanges;

  /// The account that is signed in right now, if any.
  ClubAccount? get currentAccount;

  /// Throws an [AuthException] with a readable message when it fails.
  Future<void> signIn({required String email, required String password});

  /// Creates the account and signs it in. Throws an [AuthException] when it
  /// fails. The new account's email is not verified yet.
  Future<void> signUp({
    required String clubName,
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// Sends a verification link to the signed-in account's email address,
  /// using Firebase's own email service.
  ///
  /// Throws an [AuthException] when it fails, with the code
  /// `too-many-requests` when Firebase limits how often emails are sent.
  Future<void> sendEmailVerification();

  /// Reloads the signed-in account from the server, so a link opened in the
  /// browser or email app shows up, and returns it (null when signed out).
  ///
  /// When the email is verified, the ID token is refreshed too, so Firestore
  /// security rules see `email_verified == true` right away.
  ///
  /// Throws an [AuthException] when it fails.
  Future<ClubAccount?> reloadAccount();
}

/// An auth failure with a message that can be shown to the user.
class AuthException implements Exception {
  const AuthException(this.message, {this.code});

  /// Firebase's code for the error used when Firebase limits requests.
  static const tooManyRequests = 'too-many-requests';

  final String message;

  /// The Firebase error code, if known, for example [tooManyRequests].
  final String? code;

  @override
  String toString() => message;
}

/// Turns a Firebase Authentication error code into a readable message.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Incorrect email or password.';
    case 'invalid-email':
      return 'Enter a valid email address.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'email-already-in-use':
      return 'An account already exists for this email.';
    case 'weak-password':
      return 'This password is too weak. Try a longer one.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a moment and try again.';
    case 'network-request-failed':
      return 'No internet connection. Check your connection and try again.';
    case 'operation-not-allowed':
      return 'Email sign-in is not enabled for this app.';
    case 'user-token-expired':
      return 'Your session has expired. Please log in again.';
    default:
      return 'Something went wrong. Please try again.';
  }
}

/// Turns a Firebase error from sending a verification email into a readable
/// message.
String verificationEmailErrorMessage(String code) {
  if (code == AuthException.tooManyRequests) {
    return 'Too many verification emails were requested. Please wait a few '
        'minutes and try again.';
  }
  return authErrorMessage(code);
}
