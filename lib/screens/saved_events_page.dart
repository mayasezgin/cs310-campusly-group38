import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/event_provider.dart';
import '../state/saved_events.dart';
import 'saved_screen.dart';

/// The Saved Events screen as a page of its own, with a back button.
///
/// Saved is not a tab, so this page opens from Profile (for guests and
/// signed-in users alike) and from the Saved shortcut on Home. Bookmarks
/// come from the shared [SavedEvents], so they stay in sync with every
/// other screen and stay stored on the device.
class SavedEventsPage extends StatelessWidget {
  const SavedEventsPage({super.key, required this.onExploreEvents});

  /// Shows the Events tab. Called after this page closes, when the list is
  /// empty and the student taps Explore Events.
  final VoidCallback onExploreEvents;

  static const title = 'Saved Events';

  /// Opens the page on top of the current screen.
  static Future<void> open(
    BuildContext context, {
    required VoidCallback onExploreEvents,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SavedEventsPage(onExploreEvents: onExploreEvents),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final events = context.watch<EventProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: SafeArea(
        child: SavedScreen(
          events: events.events,
          savedEvents: context.read<SavedEvents>(),
          onExploreEvents: () {
            Navigator.of(context).pop();
            onExploreEvents();
          },
          isLoading: events.isLoading,
          loadError: events.errorMessage,
          onRetry: events.retry,
        ),
      ),
    );
  }
}
