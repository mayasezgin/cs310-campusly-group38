
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/state/saved_events.dart';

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

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading campus events...'), findsOneWidget);
    expect(find.text('No campus events available yet.'), findsNothing);
  });

  testWidgets('Events screen shows empty state', (tester) async {
    final savedEvents = SavedEvents();
    addTearDown(savedEvents.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventsScreen(
            events: const [],
            savedEvents: savedEvents,
          ),
        ),
      ),
    );

    expect(find.text('No campus events available yet.'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
  });

  testWidgets('Events screen shows error and supports retry',
      (tester) async {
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

    expect(find.text('Could not load campus events.'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();

    expect(retryCount, 1);
    expect(find.text('No campus events available yet.'), findsNothing);
  });
}
