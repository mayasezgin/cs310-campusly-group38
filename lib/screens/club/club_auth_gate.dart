import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/club_auth_provider.dart';
import 'account_profile_screen.dart';
import 'club_dashboard_screen.dart';
import 'club_login_screen.dart';
import 'verify_email_screen.dart';

class ClubAuthGate extends StatelessWidget {
  const ClubAuthGate({super.key, this.child = const ClubDashboardScreen()});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();

    if (auth.status == AuthStatus.unknown) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final account = auth.account;

    if (account == null) {
      return const ClubLoginScreen();
    }

    if (account.needsProfile) {
      return AccountProfileScreen(initialName: account.name);
    }

    if (auth.needsEmailVerification) {
      return const VerifyEmailScreen();
    }

    if (auth.canManageEvents) {
      return child;
    }

    if (account.isStudent) {
      return const StudentAccountScreen();
    }

    return const ClubLoginScreen();
  }
}
