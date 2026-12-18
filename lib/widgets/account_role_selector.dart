import 'package:flutter/material.dart';

import '../models/user_profile.dart';

class AccountRoleSelector extends StatelessWidget {
  const AccountRoleSelector({
    super.key,
    required this.role,
    required this.onChanged,
  });

  final UserRole role;
  final ValueChanged<UserRole>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<UserRole>(
      segments: const [
        ButtonSegment(
          value: UserRole.student,
          label: Text('Student'),
          icon: Icon(Icons.school_outlined),
        ),
        ButtonSegment(
          value: UserRole.club,
          label: Text('Club'),
          icon: Icon(Icons.groups_outlined),
        ),
      ],
      selected: {role},
      onSelectionChanged: onChanged == null
          ? null
          : (selection) => onChanged!(selection.single),
    );
  }
}
