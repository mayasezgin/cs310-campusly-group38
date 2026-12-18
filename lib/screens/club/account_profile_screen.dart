import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../state/club_auth_provider.dart';
import '../../widgets/account_role_selector.dart';

class AccountProfileScreen extends StatefulWidget {
  const AccountProfileScreen({super.key, required this.initialName});

  final String initialName;

  @override
  State<AccountProfileScreen> createState() => _AccountProfileScreenState();
}

class _AccountProfileScreenState extends State<AccountProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  UserRole _role = UserRole.club;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _error = null);

    try {
      await context.read<ClubAuthProvider>().completeProfile(
        name: _name.text.trim(),
        role: _role,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Complete Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Choose your account type'),
                const SizedBox(height: 16),
                AccountRoleSelector(
                  role: _role,
                  onChanged: auth.isBusy
                      ? null
                      : (role) => setState(() => _role = role),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: _role == UserRole.club
                        ? 'Club Name'
                        : 'Full Name',
                  ),
                  validator: (value) {
                    final length = value?.trim().length ?? 0;
                    return length < 3 || length > 60
                        ? 'Enter a name between 3 and 60 characters.'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                FilledButton(
                  onPressed: auth.isBusy ? null : _save,
                  child: const Text('Continue'),
                ),
                TextButton(
                  onPressed: auth.isBusy ? null : auth.signOut,
                  child: const Text('Log Out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StudentAccountScreen extends StatelessWidget {
  const StudentAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Student Account')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Welcome, ${auth.account?.name ?? 'Student'}'),
              const SizedBox(height: 16),
              const Text('Your student account is ready.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Back to Campusly'),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : auth.signOut,
                child: const Text('Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
