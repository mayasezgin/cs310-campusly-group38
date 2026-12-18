import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../models/user_profile.dart';
import '../../widgets/account_role_selector.dart';
import '../../state/club_auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../../utils/validators.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/form/labeled_text_field.dart';
import '../../widgets/form/password_field.dart';
import '../../widgets/primary_button.dart';

/// Sign-up screen where a student club creates its account.
///
/// Creates a Firebase Authentication account through [ClubAuthProvider],
/// saves the club name on it and sends a verification email. The new account
/// is signed in right away, so closing this screen lands on the email
/// verification screen, which opens the Club Dashboard once it's verified.
class ClubSignUpScreen extends StatefulWidget {
  const ClubSignUpScreen({super.key});

  static const routeName = '/club/signup';

  @override
  State<ClubSignUpScreen> createState() => _ClubSignUpScreenState();
}

class _ClubSignUpScreenState extends State<ClubSignUpScreen> {
  static const _minPasswordLength = 8;

  final _formKey = GlobalKey<FormState>();
  final _clubNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  /// Error from Firebase, for example an email that is already in use.
  String? _errorMessage;
  UserRole _role = UserRole.club;

  @override
  void dispose() {
    _clubNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<ClubAuthProvider>();
    final email = _emailController.text.trim();
    try {
      await auth.signUp(
        clubName: _clubNameController.text.trim(),
        email: email,
        password: _passwordController.text,
        role: _role,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
      return;
    }
    if (!mounted) return;

    // The account exists even if the email failed; the next screen can
    // resend it.
    await showConfirmationDialog(
      context,
      title: 'Account Created',
      message: auth.verificationEmailError == null
          ? 'We sent a verification link to $email. Verify your email to '
                'open the Club Dashboard.'
          : "We couldn't send the verification email. You can send it "
                'again on the next screen.',
      buttonLabel: 'Continue',
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isBusy = context.select<ClubAuthProvider, bool>((a) => a.isBusy);

    return Scaffold(
      appBar: AppBar(title: const Text('Club Login'), centerTitle: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClubHero(
                  eyebrow: 'Campusly · New account',
                  title: _role == UserRole.club
                      ? 'Club Sign Up'
                      : 'Student Sign Up',
                  subtitle: _role == UserRole.club
                      ? 'Register your club to publish campus events'
                      : 'Join the Campusly community',
                ),
                const SizedBox(height: AppSpacing.xl),
                const Text('Account Type'),
                const SizedBox(height: AppSpacing.sm),
                AccountRoleSelector(
                  role: _role,
                  onChanged: isBusy
                      ? null
                      : (role) => setState(() => _role = role),
                ),
                const SizedBox(height: AppSpacing.lg),
                LabeledTextField(
                  label: _role == UserRole.club ? 'Club Name' : 'Full Name',
                  controller: _clubNameController,
                  hintText: _role == UserRole.club
                      ? 'e.g. Campus Sustainability Club'
                      : 'Your full name',
                  textInputAction: TextInputAction.next,
                  validator: (value) => Validators.length(
                    value,
                    _role == UserRole.club ? 'Club name' : 'Full name',
                    min: 3,
                    max: 60,
                  ),
                ),
                LabeledTextField(
                  label: 'Email',
                  controller: _emailController,
                  hintText: 'club@university.edu',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                ),
                PasswordField(
                  label: 'Password',
                  controller: _passwordController,
                  hintText: 'At least $_minPasswordLength characters',
                  textInputAction: TextInputAction.next,
                  validator: (value) =>
                      Validators.password(value, minLength: _minPasswordLength),
                ),
                PasswordField(
                  label: 'Confirm Password',
                  controller: _confirmController,
                  hintText: 'Re-enter your password',
                  textInputAction: TextInputAction.done,
                  validator: (value) => Validators.confirmPassword(
                    value,
                    _passwordController.text,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        color: colors.onSecondaryContainer,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          _role == UserRole.club
                              ? 'Your club name will be shown on the events you publish.'
                              : 'Your name will be shown on your community posts.',
                          style: AppTextStyles.caption(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (_errorMessage != null)
                  FormErrorBanner(message: _errorMessage!),
                PrimaryButton(
                  label: 'Sign Up',
                  onPressed: _signUp,
                  isLoading: isBusy,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Already have an account?'),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Log In'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
