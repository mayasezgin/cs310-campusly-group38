import 'package:flutter/material.dart';

import '../models/event.dart';
import '../state/saved_events.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({
    super.key,
    required this.events,
    required this.savedEvents,
    required this.onExploreEvents,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
  });

  /// The loaded events; saved IDs with no event here (deleted, or not loaded
  /// yet) are skipped.
  final List<Event> events;
  final SavedEvents savedEvents;
  final VoidCallback onExploreEvents;

  /// Whether [events] are still loading.
  final bool isLoading;

  /// A readable message when loading [events] failed, otherwise null.
  final String? loadError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: savedEvents,
      builder: (context, child) {
        final saved = events.where((event) => savedEvents.isSaved(event.id));
        if (saved.isEmpty) {
          // Saved events that haven't loaded yet: wait, or offer to retry,
          // instead of saying nothing is saved.
          final hasSavedIds = savedEvents.savedIds.isNotEmpty;
          if (hasSavedIds && isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (hasSavedIds && loadError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(loadError!, textAlign: TextAlign.center),
                    if (onRetry != null) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: onRetry,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          return Center(
            child: FilledButton(
              onPressed: onExploreEvents,
              child: const Text('Explore Events'),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final event in saved)
              Card(
                child: ListTile(
                  title: Text(event.title),
                  subtitle: Text(event.location),
                  trailing: TextButton(
                    onPressed: () => savedEvents.unsave(event.id),
                    child: const Text('Remove'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
