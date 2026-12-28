import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../state/club_auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/account_role_selector.dart';
import '../../widgets/auth_page.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/form/labeled_text_field.dart';
import '../../widgets/primary_button.dart';

/// Asks a signed-in account without a profile (one created before account
/// types existed) whether it is a student or a club, and for its name.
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
    // A second tap can arrive before the button shows that it is busy.
    if (context.read<ClubAuthProvider>().isBusy) return;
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
    final isClub = _role == UserRole.club;

    return AuthPage(
      title: 'Complete your profile',
      subtitle: 'Choose your account type to continue.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldLabel(
                label: 'Account Type',
                child: AccountRoleSelector(
                  role: _role,
                  onChanged: auth.isBusy
                      ? null
                      : (role) => setState(() => _role = role),
                ),
              ),
              LabeledTextField(
                label: isClub ? 'Club Name' : 'Full Name',
                controller: _name,
                hintText: isClub
                    ? 'e.g. Campus Sustainability Club'
                    : 'Your full name',
                textInputAction: TextInputAction.done,
                validator: (value) {
                  final length = value?.trim().length ?? 0;
                  return length < 3 || length > 60
                      ? 'Enter a name between 3 and 60 characters.'
                      : null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_error != null) FormErrorBanner(message: _error!),
              PrimaryButton(
                label: 'Continue',
                onPressed: auth.isBusy ? null : _save,
                isLoading: auth.isBusy,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: auth.isBusy ? null : auth.signOut,
          child: const Text('Log Out'),
        ),
      ],
    );
  }
}

/// Shown once a student account is ready, when the account flow was opened
/// from a place that doesn't close it by itself.
class StudentAccountScreen extends StatelessWidget {
  const StudentAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();

    return AuthPage(
      title: 'Welcome, ${auth.account?.name ?? 'Student'}',
      subtitle: 'Your student account is ready.',
      children: [
        PrimaryButton(
          label: 'Back to Campusly',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: auth.isBusy ? null : auth.signOut,
          child: const Text('Log Out'),
        ),
      ],
    );
  }
}
