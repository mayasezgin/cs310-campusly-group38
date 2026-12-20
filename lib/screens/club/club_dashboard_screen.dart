import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event.dart';
import '../../repositories/data_exception.dart';
import '../../state/club_auth_provider.dart';
import '../../state/event_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../../utils/date_labels.dart';
import '../../utils/event_category_labels.dart';
import '../../widgets/club_event_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/event_poster.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/skeleton.dart';
import 'add_event_screen.dart';
import '../../widgets/confirmation_dialog.dart';
import '../../widgets/feedback_snack_bar.dart';

/// Dashboard for a logged-in club: shows the club's own events from
/// Firestore and lets the club add, edit and delete events or log out.
///
/// Shown through the club auth gate, so it is only reachable when signed in.
/// It opens from the Profile tab, and its back button returns there with the
/// club still signed in, so the club keeps the five tabs without logging out.
/// The events come from [EventProvider], filtered by the club's Firebase UID,
/// so a change made anywhere in the app shows up here by itself.
class ClubDashboardScreen extends StatefulWidget {
  const ClubDashboardScreen({super.key});

  static const routeName = '/club/dashboard';

  @override
  State<ClubDashboardScreen> createState() => _ClubDashboardScreenState();
}

class _ClubDashboardScreenState extends State<ClubDashboardScreen> {
  /// Opens the event form: empty to add an event, filled in to edit [event].
  Future<void> _openForm({Event? event}) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: AddEventScreen.routeName),
        builder: (_) => ClubTheme(child: AddEventScreen(event: event)),
      ),
    );
  }

  Future<void> _deleteEvent(Event event) async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete event?',
      message:
          '"${event.title}" will be removed for all students. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<EventProvider>().deleteEvent(event.id);
      messenger.showFeedback('Event deleted.', kind: FeedbackKind.success);
    } on DataException catch (e) {
      messenger.showFeedback(e.message, kind: FeedbackKind.error);
    }
  }

  Future<void> _logOut() async {
    final messenger = ScaffoldMessenger.of(context);
    // The auth gate replaces this screen with Club Login after logout.
    await context.read<ClubAuthProvider>().signOut();
    messenger.showFeedback('You have been logged out.');
  }

  void _showEvent(Event event) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => _EventPreviewSheet(
        event: event,
        onEdit: () {
          Navigator.of(sheetContext).pop();
          _openForm(event: event);
        },
        onDelete: () {
          Navigator.of(sheetContext).pop();
          _deleteEvent(event);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = context
        .select<ClubAuthProvider, ({String uid, String name})?>(
          (auth) => auth.account == null
              ? null
              : (uid: auth.account!.uid, name: auth.account!.clubName),
        );
    final provider = context.watch<EventProvider>();
    final events = account == null
        ? const <Event>[]
        : provider.eventsOwnedBy(account.uid);
    final isLoaded = !provider.isLoading && !provider.hasError;
    final count = events.length;
    final now = DateTime.now();
    final upcoming = events.where((e) => e.endAt.isAfter(now)).length;

    return Scaffold(
      // The standard back button, shown whenever there is a page below,
      // such as Profile.
      appBar: AppBar(title: const Text('Club Dashboard')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      // The app bar already spaces the hero from the top.
                      AppSpacing.sm,
                      AppSpacing.xl,
                      0,
                    ),
                    sliver: SliverList.list(
                      children: [
                        ClubHero(
                          eyebrow: 'Welcome back',
                          title: account?.name ?? 'Your Club',
                          subtitle: 'Bring your campus community together.',
                          child: isLoaded
                              ? Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.sm,
                                  children: [
                                    _HeroStat(value: count, label: 'published'),
                                    _HeroStat(
                                      value: upcoming,
                                      label: 'upcoming',
                                    ),
                                  ],
                                )
                              : provider.isLoading
                              // Where the two numbers will show.
                              ? SkeletonPulse(
                                  label: 'Loading event counts',
                                  child: Wrap(
                                    spacing: AppSpacing.sm,
                                    children: [
                                      for (final width in [104.0, 104.0])
                                        SkeletonBlock(
                                          width: width,
                                          height: 30,
                                          radius: 20,
                                          color: ClubPalette.accent.withValues(
                                            alpha: 0.35,
                                          ),
                                        ),
                                    ],
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Your Posted Events',
                                style: AppTextStyles.sectionTitle(context),
                              ),
                            ),
                            if (isLoaded)
                              Text(
                                '$count ${count == 1 ? 'event' : 'events'}',
                                style: AppTextStyles.caption(context),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                  if (provider.isLoading)
                    const _ListPadding(
                      child: SkeletonList(
                        label: 'Loading your events',
                        count: 3,
                        spacing: 0,
                        builder: _eventSkeleton,
                      ),
                    )
                  else if (provider.hasError)
                    _ListPadding(
                      child: EmptyState.error(
                        title: 'Could not load your events',
                        message: provider.errorMessage!,
                        onRetry: provider.retry,
                      ),
                    )
                  else if (events.isEmpty)
                    // Create Your First Event, below, adds one.
                    const _ListPadding(
                      child: EmptyState(
                        icon: Icons.event_note_outlined,
                        tone: AppColors.academicTone,
                        title: 'No events yet',
                        message:
                            'Your club has not published any events. Create '
                            'your first event to reach students on campus.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      sliver: SliverList.builder(
                        itemCount: events.length,
                        itemBuilder: (context, index) => ClubEventCard(
                          event: events[index],
                          onTap: () => _showEvent(events[index]),
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.lg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // In the bottom bar slot, so snack bars show above the buttons.
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: isLoaded && events.isEmpty
                    ? 'Create Your First Event'
                    : 'Add Event',
                icon: Icons.add,
                onPressed: _openForm,
              ),
              TextButton.icon(
                onPressed: _logOut,
                icon: const Icon(Icons.logout),
                label: const Text('Log Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _eventSkeleton(BuildContext context) => const ClubEventCardSkeleton();

/// A box in the page's side margins, as a sliver.
class _ListPadding extends StatelessWidget {
  const _ListPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    sliver: SliverToBoxAdapter(child: child),
  );
}

/// A number with a label on the hero, such as "3 published".
class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: ClubPalette.accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$value ',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(text: label),
          ],
        ),
        style: AppTextStyles.caption(
          context,
        )?.copyWith(color: ClubPalette.primary, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _EventPreviewSheet extends StatelessWidget {
  const _EventPreviewSheet({
    required this.event,
    required this.onEdit,
    required this.onDelete,
  });

  final Event event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 140,
              child: EventPoster(
                event: event,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(event.title, style: AppTextStyles.sectionTitle(context)),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(eventTimeRangeLabel(event.startAt, event.endAt)),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: Text(event.location),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.category_outlined),
              title: Text(categoryLabel(event.category)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(event.description, style: AppTextStyles.body(context)),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
