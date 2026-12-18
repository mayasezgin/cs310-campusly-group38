import '../models/user_profile.dart';

abstract class UserProfileRepository {
  Future<UserProfile?> getProfile(String uid);

  Stream<UserProfile?> watchProfile(String uid);

  Future<void> createProfile(UserProfile profile);
}
