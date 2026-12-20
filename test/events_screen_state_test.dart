import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/widgets/compact_event_card.dart';
import 'package:campusly/widgets/skeleton.dart';

void main() {
  testWidgets('Events screen shows loading state', (tester) async {
    final savedEvents = SavedEvents();
    addTearDown(savedEvents.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventsScreen(
            events: const [],
            savedEvents: savedEvents,
            isLoading: true,
          ),
        ),
      ),
    );

    // Placeholders shaped like the events, under the real search and
    // filters, instead of a spinner.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(SkeletonPulse), findsOneWidget);
    expect(find.bySemanticsLabel('Loading campus events'), findsOneWidget);
    expect(find.byType(CompactEventCardSkeleton), findsWidgets);
    expect(find.text('Events'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('No campus events yet'), findsNothing);
  });

  testWidgets('Events screen shows empty state', (tester) async {
    final savedEvents = SavedEvents();
    addTearDown(savedEvents.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventsScreen(events: const [], savedEvents: savedEvents),
        ),
      ),
    );

    expect(find.text('No campus events yet'), findsOneWidget);
    expect(find.byIcon(Icons.event_outlined), findsOneWidget);
    // Nothing to search yet, so no search field or filters.
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Events screen shows error and supports retry', (tester) async {
    final savedEvents = SavedEvents();
    addTearDown(savedEvents.dispose);

    int retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventsScreen(
            events: const [],
            savedEvents: savedEvents,
            loadError: 'Network error',
            onRetry: () {
              retryCount++;
            },
          ),
        ),
      ),
    );

    expect(find.text('Could not load campus events'), findsOneWidget);
    expect(find.text('Network error'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();

    expect(retryCount, 1);
    expect(find.text('No campus events yet'), findsNothing);
  });
}
