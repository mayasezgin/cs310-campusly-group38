import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/club_auth_provider.dart';
import 'club_dashboard_screen.dart';
import 'club_login_screen.dart';
import 'verify_email_screen.dart';

/// Entry point of the club side.
///
/// Shows [child] (the Club Dashboard by default) when a club with a verified
/// email is signed in, the email verification screen when the club is signed
/// in but not verified yet, and the Club Login screen otherwise. Because it
/// rebuilds when the login state changes:
/// - a club that reopens the app goes straight to its dashboard (or to the
///   verification screen while its email isn't verified),
/// - a successful login opens the dashboard, or the verification screen,
/// - sign-up opens the verification screen, and verifying opens the
///   dashboard,
/// - after logout the login screen comes back, and the dashboard is no longer
///   in the navigation history, so the back button can't return to it.
class ClubAuthGate extends StatelessWidget {
  const ClubAuthGate({super.key, this.child = const ClubDashboardScreen()});

  /// The protected screen to show to a signed-in club.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final status = context.select<ClubAuthProvider, AuthStatus>(
      (auth) => auth.status,
    );
    switch (status) {
      case AuthStatus.unknown:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AuthStatus.emailNotVerified:
        return const VerifyEmailScreen();
      case AuthStatus.signedIn:
        return child;
      case AuthStatus.signedOut:
        return const ClubLoginScreen();
    }
  }
}
