/// A signed-in club account.
///
/// Screens use this model instead of Firebase's `User`, so they don't depend
/// on Firebase directly.
class ClubAccount {
  const ClubAccount({
    required this.uid,
    required this.email,
    required this.clubName,
  });

  /// The club's Firebase user ID. Events created by the club store this ID.
  final String uid;
  final String email;
  final String clubName;
}
