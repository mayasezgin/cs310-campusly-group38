import 'user_profile.dart';

/// A signed-in Campusly account.
///
/// Screens use this model instead of Firebase's `User`, so they don't depend
/// on Firebase directly.
class ClubAccount {
  const ClubAccount({
    required this.uid,
    required this.email,
    required this.clubName,
    required this.emailVerified,
    this.role = UserRole.club,
  });

  /// The club's Firebase user ID. Events created by the club store this ID.
  final String uid;
  final String email;
  final String clubName;

  /// Whether the club has opened the verification link sent to [email].
  /// Only verified clubs can open the Club Dashboard and write events.
  final bool emailVerified;

  final UserRole? role;

  String get name => clubName;
  bool get isClub => role == UserRole.club;
  bool get isStudent => role == UserRole.student;
  bool get needsProfile => role == null;
}
