import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../state/club_auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/validators.dart';
import '../../widgets/account_role_selector.dart';
import '../../widgets/auth_page.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/feedback_snack_bar.dart';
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
    // A second tap can arrive before the button shows that it is busy.
    final auth = context.read<ClubAuthProvider>();
    if (auth.isBusy) return;
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) {
      // On a small screen the fields with errors can be out of view.
      showFeedback(
        context,
        'Please fix the errors above.',
        kind: FeedbackKind.warning,
      );
      return;
    }
    FocusScope.of(context).unfocus();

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

    final nextStep = _role == UserRole.club
        ? 'open the Club Dashboard'
        : 'post in Community';

    // The account exists even if the email failed; the next screen can
    // resend it.
    await showConfirmationDialog(
      context,
      title: 'Account Created',
      message: auth.verificationEmailError == null
          ? 'We sent a verification link to $email. Verify your email to '
                '$nextStep.'
          : "We couldn't send the verification email. You can send it "
                'again on the next screen.',
      buttonLabel: 'Continue',
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select<ClubAuthProvider, bool>((a) => a.isBusy);
    final isClub = _role == UserRole.club;

    return AuthPage(
      title: 'Create your account',
      subtitle: isClub
          ? 'Your club name will be shown on the events you publish.'
          : 'Your name will be shown on your community posts.',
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
                  onChanged: isBusy
                      ? null
                      : (role) => setState(() => _role = role),
                ),
              ),
              LabeledTextField(
                label: isClub ? 'Club Name' : 'Full Name',
                controller: _clubNameController,
                hintText: isClub
                    ? 'e.g. Campus Sustainability Club'
                    : 'Your full name',
                textInputAction: TextInputAction.next,
                autofillHints: isClub ? null : const [AutofillHints.name],
                validator: (value) => Validators.length(
                  value,
                  isClub ? 'Club name' : 'Full name',
                  min: 3,
                  max: 60,
                ),
              ),
              LabeledTextField(
                label: 'Email',
                controller: _emailController,
                hintText: 'you@university.edu',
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
                validator: (value) =>
                    Validators.confirmPassword(value, _passwordController.text),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_errorMessage != null)
                FormErrorBanner(message: _errorMessage!),
              PrimaryButton(
                label: 'Sign Up',
                onPressed: _signUp,
                isLoading: isBusy,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AuthSwitchLink(
          question: 'Already have an account?',
          action: 'Log In',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
