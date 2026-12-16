import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../state/club_auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/form/form_error_banner.dart';
import '../../widgets/primary_button.dart';

/// Asks a signed-in club to verify its email before it can open the Club
/// Dashboard.
///
/// Shown by the club auth gate while the club's email isn't verified. The
/// gate opens the dashboard by itself as soon as [ClubAuthProvider] sees the
/// verification, so this screen never navigates. The status is checked when
/// the screen opens, when the club returns to the app (for example from the
/// email app) and when it taps "I've Verified My Email".
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  late final AppLifecycleListener _lifecycleListener;
  late final Timer _cooldownTicker;
  int _shownCooldownSeconds = 0;

  /// Result of the last button tap.
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _checkQuietly);
    // After the first frame, because the check updates the shared login
    // state, which can't change while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkQuietly());
    // Rebuilds only when the resend countdown shows a new number.
    _cooldownTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_cooldownSeconds(context.read<ClubAuthProvider>()) !=
          _shownCooldownSeconds) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _cooldownTicker.cancel();
    _lifecycleListener.dispose();
    super.dispose();
  }

  static int _cooldownSeconds(ClubAuthProvider auth) {
    final remaining = auth.resendCooldownRemaining;
    // Rounded up, so the countdown never shows 0 while still waiting.
    return (remaining.inMilliseconds / 1000).ceil();
  }

  void _showMessage(String message, {required bool isError}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _messageIsError = isError;
    });
  }

  /// Checks without messages: on open and when returning to the app.
  Future<void> _checkQuietly() async {
    if (!mounted) return;
    final auth = context.read<ClubAuthProvider>();
    if (!auth.needsEmailVerification) return;
    try {
      await auth.checkEmailVerified();
    } on AuthException {
      // The club can still check with the button, which shows the error.
    }
  }

  Future<void> _checkNow() async {
    setState(() => _message = null);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final verified = await context
          .read<ClubAuthProvider>()
          .checkEmailVerified();
      if (verified) {
        // The auth gate is replacing this screen with the dashboard.
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Your email has been verified.')),
          );
      } else {
        _showMessage(
          "Your email isn't verified yet. Open the link in the verification "
          'email, then tap the button again.',
          isError: true,
        );
      }
    } on AuthException catch (e) {
      _showMessage(e.message, isError: true);
    }
  }

  Future<void> _resend() async {
    setState(() => _message = null);
    final auth = context.read<ClubAuthProvider>();
    try {
      if (await auth.resendVerificationEmail()) {
        _showMessage(
          'A new verification email was sent to ${auth.account?.email}.',
          isError: false,
        );
      }
    } on AuthException catch (e) {
      _showMessage(e.message, isError: true);
    }
  }

  Future<void> _logOut() async {
    final messenger = ScaffoldMessenger.of(context);
    // The auth gate replaces this screen with Club Login after logout.
    await context.read<ClubAuthProvider>().signOut();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('You have been logged out.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final auth = context.watch<ClubAuthProvider>();
    final email = auth.account?.email ?? '';
    _shownCooldownSeconds = _cooldownSeconds(auth);

    // A message from the last tap, otherwise what happened at sign-up.
    final (message, isError) = switch (_message) {
      final message? => (message, _messageIsError),
      null when auth.verificationEmailError != null => (
        "We couldn't send the verification email. "
            '${auth.verificationEmailError} '
            'Tap Resend Verification Email to try again.',
        true,
      ),
      null when auth.verificationEmailSent => (
        'Verification email sent to $email.',
        false,
      ),
      null => (null, false),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Home'), centerTitle: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.mark_email_unread_outlined,
                size: 56,
                color: colors.primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Verify your email',
                style: AppTextStyles.screenTitle(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Confirm the email address of your club account to open the '
                'Club Dashboard and publish events.',
                style: AppTextStyles.body(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              _EmailBox(email: email),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Open the verification link we sent to this address. If you '
                "can't find the email, check your spam or junk folder. Then "
                "come back and tap I've Verified My Email.",
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (message != null)
                isError
                    ? FormErrorBanner(message: message)
                    : _SuccessBanner(message: message),
              PrimaryButton(
                label: "I've Verified My Email",
                onPressed: _checkNow,
                isLoading: auth.isCheckingEmailVerification,
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: auth.canResendVerificationEmail ? _resend : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  textStyle: AppTextStyles.button,
                ),
                child: auth.isSendingVerificationEmail
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Resend Verification Email'),
              ),
              if (_shownCooldownSeconds > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'You can request another email in '
                  '$_shownCooldownSeconds seconds.',
                  style: AppTextStyles.caption(context),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              TextButton(
                onPressed: auth.isBusy ? null : _logOut,
                child: const Text('Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailBox extends StatelessWidget {
  const _EmailBox({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.alternate_email, color: colors.onSecondaryContainer),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(email, style: AppTextStyles.boxTitle(context))),
        ],
      ),
    );
  }
}

/// Green-toned box for a successful action, the counterpart of
/// [FormErrorBanner].
class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: colors.onPrimaryContainer),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.body(
                context,
              )?.copyWith(color: colors.onPrimaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
