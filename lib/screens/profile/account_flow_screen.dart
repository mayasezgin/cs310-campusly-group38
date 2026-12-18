import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/club_auth_provider.dart';
import '../../theme/club_theme.dart';
import '../club/account_profile_screen.dart';
import '../club/club_login_screen.dart';
import '../club/verify_email_screen.dart';

/// Login, sign-up, profile completion and email verification for students
/// and clubs, opened from the Profile tab.
///
/// Unlike the club auth gate, it doesn't open the Club Dashboard: once the
/// account is ready it closes itself, so the user is back in the app and
/// stays signed in.
class AccountFlowScreen extends StatefulWidget {
  const AccountFlowScreen({super.key});

  static const routeName = '/account';

  /// Opens the flow with the Campusly palette.
  static Future<void> open(BuildContext context) =>
      Navigator.of(context).pushNamed(routeName);

  @override
  State<AccountFlowScreen> createState() => _AccountFlowScreenState();
}

class _AccountFlowScreenState extends State<AccountFlowScreen> {
  bool _closing = false;

  void _closeWhenReady() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final account = context.read<ClubAuthProvider>().account;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Welcome, ${account?.name ?? 'back'}.')),
        );
      Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();
    final account = auth.account;

    final Widget page;
    if (auth.status == AuthStatus.unknown) {
      page = const Scaffold(body: Center(child: CircularProgressIndicator()));
    } else if (account == null) {
      page = const ClubLoginScreen();
    } else if (account.needsProfile) {
      page = AccountProfileScreen(initialName: account.name);
    } else if (auth.needsEmailVerification) {
      page = const VerifyEmailScreen();
    } else {
      _closeWhenReady();
      page = const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return ClubTheme(child: page);
  }
}
