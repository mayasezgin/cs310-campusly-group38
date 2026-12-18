enum UserRole { student, club }

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.role,
  });

  final String uid;
  final String name;
  final UserRole role;

  bool get isStudent => role == UserRole.student;
  bool get isClub => role == UserRole.club;

  factory UserProfile.fromMap(Map<String, dynamic> data) {
    final uid = data['uid'];
    final name = data['name'];

    if (uid is! String ||
        uid.isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      throw const FormatException('Invalid user profile.');
    }

    final role = switch (data['role']) {
      'student' => UserRole.student,
      'club' => UserRole.club,
      _ => throw const FormatException('Invalid user role.'),
    };

    return UserProfile(uid: uid, name: name, role: role);
  }

  Map<String, dynamic> toMap() => {'uid': uid, 'name': name, 'role': role.name};
}
