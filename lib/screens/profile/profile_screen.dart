import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/club_account.dart';
import '../../state/club_auth_provider.dart';
import '../../state/collaboration_provider.dart';
import '../../state/collaboration_request_provider.dart';
import '../../state/saved_events.dart';
import '../../state/showcase_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../../widgets/initials_avatar.dart';
import '../club/club_dashboard_screen.dart';
import '../club/club_signup_screen.dart';
import '../community/community_widgets.dart';
import '../community/my_community_screen.dart';
import '../saved_events_page.dart';
import 'account_flow_screen.dart';
import '../../widgets/feedback_snack_bar.dart';

/// The Profile tab: the account (login, sign-up, logout), saved events, and
/// shortcuts to the student's Community content or the club's dashboard.
///
/// Students and clubs browse the whole app while signed in; a club opens its
/// dashboard from here and comes back with the back button, still signed in.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onExploreEvents});

  /// Switches to the Events tab, from the empty Saved Events page.
  final VoidCallback onExploreEvents;

  /// The page is at most this wide on large screens.
  static const maxContentWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ClubAuthProvider>();
    final account = auth.account;
    final gutter = AppSpacing.pageGutter(MediaQuery.sizeOf(context).width);

    return ClubTheme(
      child: ColoredBox(
        color: AppColors.background,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            gutter,
            AppSpacing.lg,
            gutter,
            AppSpacing.xl,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Profile',
                        style: AppTextStyles.screenTitle(context),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _AccountCard(account: account, auth: auth),
                    if (account != null &&
                        account.isClub &&
                        auth.canManageEvents) ...[
                      const _GroupLabel('Club'),
                      _LinkGroup(
                        children: [
                          _LinkRow(
                            icon: Icons.dashboard_outlined,
                            tone: AppColors.diningTone,
                            title: 'Club Dashboard',
                            subtitle: 'Publish and manage your events',
                            onTap: () => Navigator.of(
                              context,
                            ).pushNamed(ClubDashboardScreen.routeName),
                          ),
                        ],
                      ),
                    ],
                    if (account != null &&
                        account.isStudent &&
                        auth.isSignedIn) ...[
                      const _GroupLabel('Community'),
                      const _CommunityLinks(),
                    ],
                    const _GroupLabel('Your campus'),
                    _LinkGroup(
                      children: [
                        _SavedEventsRow(onExploreEvents: onExploreEvents),
                      ],
                    ),
                    if (account != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      OutlinedButton.icon(
                        onPressed: auth.isBusy ? null : () => _logOut(context),
                        icon: const Icon(Icons.logout, size: AppIconSize.md),
                        label: const Text('Log Out'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(AppSizes.control),
                          foregroundColor: AppColors.error,
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.errorSoft),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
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
      icon: Icons.logout,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<ClubAuthProvider>().signOut();
    if (context.mounted) {
      showFeedback(context, 'You have been logged out.');
    }
  }
}

/// Dark green card with the account's initials, name, email, role and
/// verification, or login and sign-up buttons when signed out.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account, required this.auth});

  final ClubAccount? account;
  final ClubAuthProvider auth;

  static const _avatarTone = (
    background: AppColors.accent,
    foreground: AppColors.primary,
  );

  @override
  Widget build(BuildContext context) {
    final account = this.account;
    final textTheme = Theme.of(context).textTheme;

    final Widget details;
    final Widget? action;
    if (account == null) {
      details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Guest',
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Log in to share projects or publish club events.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.onPrimaryMuted,
            ),
          ),
        ],
      );
      action = Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: () => AccountFlowScreen.open(context),
              style: _lightButton,
              child: const Text('Log In'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: OutlinedButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(ClubSignUpScreen.routeName),
              style: _outlineOnDarkButton,
              child: const Text('Sign Up'),
            ),
          ),
        ],
      );
    } else {
      final verified = !auth.needsEmailVerification;
      details = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            account.name.isEmpty ? 'Your profile' : account.name,
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (account.email.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              account.email,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.onPrimaryMuted,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
            children: [
              _Pill(
                icon: account.isClub
                    ? Icons.groups_outlined
                    : account.isStudent
                    ? Icons.school_outlined
                    : Icons.person_outline,
                label: account.isClub
                    ? 'Club'
                    : account.isStudent
                    ? 'Student'
                    : 'Profile not finished',
                background: AppColors.surface.withValues(alpha: 0.14),
                foreground: AppColors.surface,
              ),
              _Pill(
                icon: verified
                    ? Icons.verified_outlined
                    : Icons.mark_email_unread_outlined,
                label: verified ? 'Verified' : 'Email not verified',
                background: verified
                    ? AppColors.accent
                    : AppColors.noticesTone.background,
                foreground: verified
                    ? AppColors.primary
                    : AppColors.noticesTone.foreground,
              ),
            ],
          ),
        ],
      );
      action = account.needsProfile || auth.needsEmailVerification
          ? FilledButton.icon(
              onPressed: () => AccountFlowScreen.open(context),
              style: _lightButton,
              icon: Icon(
                account.needsProfile
                    ? Icons.person_outline
                    : Icons.mark_email_unread_outlined,
                size: AppIconSize.md,
              ),
              label: Text(
                account.needsProfile
                    ? 'Complete your profile'
                    : 'Verify your email',
              ),
            )
          : null;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InitialsAvatar(
                name: account?.name ?? '',
                size: 56,
                tone: _avatarTone,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: details),
            ],
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action,
          ],
        ],
      ),
    );
  }

  /// Lime button with dark text, the card's main action.
  static final _lightButton = FilledButton.styleFrom(
    minimumSize: const Size.fromHeight(AppSizes.control),
    backgroundColor: AppColors.accent,
    foregroundColor: AppColors.primary,
    disabledBackgroundColor: AppColors.onPrimaryMuted,
    disabledForegroundColor: AppColors.primary,
  );

  /// Clear button with a light outline and white text, next to
  /// [_lightButton] on the dark card.
  ///
  /// The theme fills outlined buttons white, so the fill is cleared here:
  /// white text on the theme's fill would be invisible. Hover, focus and
  /// press add a faint white wash, and focus also brightens the outline.
  static final _outlineOnDarkButton =
      OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.control),
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.surface,
        disabledForegroundColor: AppColors.onPrimaryMuted,
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.focused)
                ? AppColors.accent
                : AppColors.onPrimaryMuted,
            width: states.contains(WidgetState.focused)
                ? AppBorders.focused
                : AppBorders.thin,
          ),
        ),
      );
}

/// A small rounded label on the account card.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The student's projects, collaborations and sent requests, with their
/// counts.
class _CommunityLinks extends StatelessWidget {
  const _CommunityLinks();

  @override
  Widget build(BuildContext context) {
    final showcases = context.watch<ShowcaseProvider>();
    final collaborations = context.watch<CollaborationProvider>();
    final requests = context.watch<CollaborationRequestProvider>();
    final pending = requests.pendingIncomingCount;
    final ideas = _count(collaborations.myCollaborations.length, 'idea');

    return _LinkGroup(
      children: [
        _LinkRow(
          icon: Icons.lightbulb_outline,
          tone: AppColors.noticesTone,
          title: 'My Projects',
          subtitle: _count(showcases.myShowcases.length, 'project'),
          onTap: () => MyCommunityScreen.open(context),
        ),
        _LinkRow(
          icon: Icons.groups_outlined,
          tone: AppColors.academicTone,
          title: 'My Collaborations',
          subtitle: pending > 0
              ? '$ideas · $pending new ${pending == 1 ? 'request' : 'requests'}'
              : ideas,
          badge: pending,
          onTap: () => MyCommunityScreen.open(
            context,
            initialTab: MyCommunityTab.collaborations,
          ),
        ),
        _LinkRow(
          icon: Icons.send_outlined,
          tone: AppColors.transportTone,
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

class _SavedEventsRow extends StatelessWidget {
  const _SavedEventsRow({required this.onExploreEvents});

  final VoidCallback onExploreEvents;

  @override
  Widget build(BuildContext context) {
    final count = context.watch<SavedEvents>().savedIds.length;
    return _LinkRow(
      icon: Icons.bookmark_outline,
      tone: AppColors.socialTone,
      title: SavedEventsPage.title,
      subtitle: count == 1 ? '1 saved event' : '$count saved events',
      onTap: () =>
          SavedEventsPage.open(context, onExploreEvents: onExploreEvents),
    );
  }
}

/// A short heading above a group of links.
class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.xl,
        0,
        AppSpacing.sm,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Links in one white card, separated by thin lines.
class _LinkGroup extends StatelessWidget {
  const _LinkGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: AppBorders.hairline,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.line,
                // Lines up with the text, past the icon.
                indent: AppSpacing.lg + _LinkRow.iconBox + AppSpacing.md,
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One link: a tinted icon, a title, a count and a chevron.
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final CategoryTone tone;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// A count of new items, shown in an orange circle. The subtitle says the
  /// same for screen readers.
  final int badge;

  static const iconBox = 40.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  width: iconBox,
                  height: iconBox,
                  decoration: BoxDecoration(
                    color: tone.background,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    icon,
                    size: AppIconSize.md,
                    color: tone.foreground,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(subtitle, style: AppTextStyles.caption(context)),
                    ],
                  ),
                ),
                if (badge > 0) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ExcludeSemantics(
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 22),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.brandOrange,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '$badge',
                        textAlign: TextAlign.center,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: AppSpacing.xs),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
