import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event.dart';
import '../../repositories/data_exception.dart';
import '../../state/club_auth_provider.dart';
import '../../state/event_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/club_theme.dart';
import '../../utils/date_labels.dart';
import '../../utils/event_category_labels.dart';
import '../../widgets/club_event_card.dart';
import '../../widgets/event_poster.dart';
import '../../widgets/primary_button.dart';
import 'add_event_screen.dart';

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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete event?'),
        content: Text(
          '"${event.title}" will be removed for all students. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await context.read<EventProvider>().deleteEvent(event.id);
      message = 'Event deleted.';
    } on DataException catch (e) {
      message = e.message;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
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
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (provider.hasError)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _ErrorState(
                        message: provider.errorMessage!,
                        onRetry: provider.retry,
                      ),
                    )
                  else if (events.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(),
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
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.sm,
              ),
              child: Column(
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
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_note_outlined, size: 64, color: colors.primary),
          const SizedBox(height: AppSpacing.lg),
          Text('No events yet', style: AppTextStyles.cardTitle(context)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Your club has not published any events. '
            'Create your first event to reach students on campus.',
            style: AppTextStyles.body(context),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off_outlined, size: 64, color: colors.error),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Could not load your events',
            style: AppTextStyles.cardTitle(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: AppTextStyles.body(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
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
