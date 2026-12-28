import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../state/club_auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_page.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/form/labeled_text_field.dart';
import '../../widgets/form/password_field.dart';
import '../../widgets/primary_button.dart';
import 'club_signup_screen.dart';
import '../../widgets/feedback_snack_bar.dart';

/// Login screen for students and authorized student clubs.
///
/// Logs in with Firebase Authentication through [ClubAuthProvider]. It is
/// shown by the club auth gate, which switches to the Club Dashboard as soon
/// as the login succeeds, so this screen doesn't navigate by itself.
class ClubLoginScreen extends StatefulWidget {
  const ClubLoginScreen({super.key});

  static const routeName = '/club/login';

  @override
  State<ClubLoginScreen> createState() => _ClubLoginScreenState();
}

class _ClubLoginScreenState extends State<ClubLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// Error from Firebase, for example a wrong password.
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    // A second tap can arrive before the button shows that it is busy.
    if (context.read<ClubAuthProvider>().isBusy) return;
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) {
      showFeedback(
        context,
        'Please fix the errors above.',
        kind: FeedbackKind.warning,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    try {
      await context.read<ClubAuthProvider>().signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select<ClubAuthProvider, bool>((a) => a.isBusy);

    return AuthPage(
      title: 'Welcome back',
      subtitle: 'Log in with your student or club account.',
      children: [
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledTextField(
                  label: 'Email',
                  controller: _emailController,
                  hintText: 'you@university.edu',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                PasswordField(
                  label: 'Password',
                  controller: _passwordController,
                  textInputAction: TextInputAction.done,
                  // Only sign-up checks the length. Here Firebase decides
                  // whether the password is right.
                  validator: (value) => Validators.required(value, 'Password'),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_errorMessage != null)
                  FormErrorBanner(message: _errorMessage!),
                PrimaryButton(
                  label: 'Log In',
                  onPressed: _logIn,
                  isLoading: isBusy,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AuthSwitchLink(
          question: "Don't have an account?",
          action: 'Sign Up',
          onPressed: () =>
              Navigator.of(context).pushNamed(ClubSignUpScreen.routeName),
        ),
      ],
    );
  }
}
