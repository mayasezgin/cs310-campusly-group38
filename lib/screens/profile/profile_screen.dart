import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/club_account.dart';
import '../../state/club_auth_provider.dart';
import '../../state/collaboration_provider.dart';
import '../../state/collaboration_request_provider.dart';
import '../../state/event_provider.dart';
import '../../state/saved_events.dart';
import '../../state/showcase_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../club/club_dashboard_screen.dart';
import '../club/club_signup_screen.dart';
import '../community/community_widgets.dart';
import '../community/my_community_screen.dart';
import '../saved_screen.dart';
import 'account_flow_screen.dart';

/// The Profile tab: the account (login, sign-up, logout), saved events, and
/// shortcuts to the student's Community content or the club's dashboard.
///
/// Students and clubs browse the whole app while signed in; a club opens its
/// dashboard from here and comes back with the back button, still signed in.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onExploreEvents});

  /// Switches to the Events tab, from the empty Saved Events page.
  final VoidCallback onExploreEvents;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();
    final account = auth.account;

    return ClubTheme(
      child: ColoredBox(
        color: ClubPalette.background,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            _AccountHeader(account: account, auth: auth),
            const SizedBox(height: AppSpacing.xl),
            if (account != null && account.isClub && auth.canManageEvents) ...[
              const _SectionLabel('Club'),
              _ProfileTile(
                icon: Icons.dashboard_outlined,
                title: 'Club Dashboard',
                subtitle: 'Publish and manage your events',
                onTap: () => Navigator.of(
                  context,
                ).pushNamed(ClubDashboardScreen.routeName),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            if (account != null && account.isStudent && auth.isSignedIn) ...[
              const _SectionLabel('Community'),
              const _StudentCommunityTiles(),
              const SizedBox(height: AppSpacing.lg),
            ],
            const _SectionLabel('Your campus'),
            _SavedEventsTile(onExploreEvents: onExploreEvents),
            if (account != null) ...[
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton.icon(
                onPressed: auth.isBusy ? null : () => _logOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Log Out'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _logOut(BuildContext context) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Log out?',
      message: 'You can keep browsing Campusly without an account.',
      confirmLabel: 'Log Out',
    );
    if (!confirmed || !context.mounted) return;
    await context.read<ClubAuthProvider>().signOut();
    if (context.mounted) {
      showCommunitySnackBar(context, 'You have been logged out.');
    }
  }
}

/// Dark green card with the account's name, email and role, or login and
/// sign-up buttons when signed out.
class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.account, required this.auth});

  final ClubAccount? account;
  final ClubAuthProvider auth;

  @override
  Widget build(BuildContext context) {
    final account = this.account;
    if (account == null) {
      return ClubHero(
        eyebrow: 'Campusly · Profile',
        title: 'Welcome',
        subtitle: 'Log in to share projects or publish club events.',
        child: Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => AccountFlowScreen.open(context),
                style: FilledButton.styleFrom(
                  backgroundColor: ClubPalette.accent,
                  foregroundColor: ClubPalette.primary,
                  minimumSize: const Size.fromHeight(46),
                ),
                child: const Text('Log In'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(ClubSignUpScreen.routeName),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  minimumSize: const Size.fromHeight(46),
                ),
                child: const Text('Sign Up'),
              ),
            ),
          ],
        ),
      );
    }

    final role = account.isClub
        ? 'Club'
        : account.isStudent
        ? 'Student'
        : 'Profile not finished';
    final needsAction = account.needsProfile || auth.needsEmailVerification;

    return ClubHero(
      eyebrow: role,
      title: account.name.isEmpty ? 'Your profile' : account.name,
      subtitle: account.email,
      child: needsAction
          ? FilledButton.icon(
              onPressed: () => AccountFlowScreen.open(context),
              icon: Icon(
                account.needsProfile
                    ? Icons.person_outline
                    : Icons.mark_email_unread_outlined,
              ),
              label: Text(
                account.needsProfile
                    ? 'Complete your profile'
                    : 'Verify your email',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: ClubPalette.accent,
                foregroundColor: ClubPalette.primary,
              ),
            )
          : const Row(
              children: [
                Icon(Icons.verified_outlined, color: ClubPalette.accent),
                SizedBox(width: AppSpacing.sm),
                Text('Verified account', style: TextStyle(color: Colors.white)),
              ],
            ),
    );
  }
}

class _StudentCommunityTiles extends StatelessWidget {
  const _StudentCommunityTiles();

  @override
  Widget build(BuildContext context) {
    final showcases = context.watch<ShowcaseProvider>();
    final collaborations = context.watch<CollaborationProvider>();
    final requests = context.watch<CollaborationRequestProvider>();
    final pending = requests.pendingIncomingCount;

    return Column(
      children: [
        _ProfileTile(
          icon: Icons.auto_awesome_outlined,
          title: 'My Projects',
          subtitle: _count(showcases.myShowcases.length, 'project'),
          onTap: () => MyCommunityScreen.open(context),
        ),
        _ProfileTile(
          icon: Icons.groups_2_outlined,
          title: 'My Collaborations',
          subtitle: pending > 0
              ? '${_count(collaborations.myCollaborations.length, 'idea')}'
                    ' · $pending new ${pending == 1 ? 'request' : 'requests'}'
              : _count(collaborations.myCollaborations.length, 'idea'),
          badge: pending,
          onTap: () => MyCommunityScreen.open(
            context,
            initialTab: MyCommunityTab.collaborations,
          ),
        ),
        _ProfileTile(
          icon: Icons.send_outlined,
          title: 'Sent Requests',
          subtitle: _count(requests.sentRequests.length, 'request'),
          onTap: () => MyCommunityScreen.open(
            context,
            initialTab: MyCommunityTab.requests,
          ),
        ),
      ],
    );
  }

  static String _count(int n, String noun) =>
      n == 1 ? '1 $noun' : '$n ${noun}s';
}

class _SavedEventsTile extends StatelessWidget {
  const _SavedEventsTile({required this.onExploreEvents});

  final VoidCallback onExploreEvents;

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SavedEvents>();
    final count = saved.savedIds.length;
    return _ProfileTile(
      icon: Icons.bookmark_outline,
      title: 'Saved Events',
      subtitle: count == 1 ? '1 saved event' : '$count saved events',
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (pageContext) {
            final events = pageContext.watch<EventProvider>();
            return Scaffold(
              appBar: AppBar(title: const Text('Saved Events')),
              body: SafeArea(
                child: SavedScreen(
                  events: events.events,
                  savedEvents: pageContext.read<SavedEvents>(),
                  onExploreEvents: () {
                    Navigator.of(pageContext).pop();
                    onExploreEvents();
                  },
                  isLoading: events.isLoading,
                  loadError: events.errorMessage,
                  onRetry: events.retry,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 4),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: ClubPalette.muted,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: ClubPalette.line),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          leading: CircleAvatar(
            backgroundColor: ClubPalette.mint,
            foregroundColor: ClubPalette.primary,
            child: Badge(
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              child: Icon(icon),
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: ClubPalette.ink,
            ),
          ),
          subtitle: Text(subtitle, style: AppTextStyles.caption(context)),
          trailing: const Icon(Icons.chevron_right, color: ClubPalette.muted),
        ),
      ),
    );
  }
}
