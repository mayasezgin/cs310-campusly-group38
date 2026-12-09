
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campusly/models/event.dart';
import 'package:campusly/screens/home_screen.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/widgets/event_card.dart';

void main() {
  late SavedEvents savedEvents;

  setUp(() {
    savedEvents = SavedEvents();
  });

  tearDown(() {
    savedEvents.dispose();
  });

  Future<void> showHome(
    WidgetTester tester, {
    List<Event>? events,
    bool isLoading = false,
    String? error,
    VoidCallback? onRetry,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            savedEvents: savedEvents,
            events: events,
            isLoadingEvents: isLoading,
            eventsLoadError: error,
            onRetryEvents: onRetry,
          ),
        ),
      ),
    );
  }

  testWidgets('Home shows events loading state', (tester) async {
    await showHome(tester, isLoading: true);

    expect(
      find.text('Loading upcoming events...'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Home shows empty events state', (tester) async {
    await showHome(tester, events: []);

    expect(
      find.text('No upcoming events available yet.'),
      findsOneWidget,
    );
  });

  testWidgets('Home shows events loading error', (tester) async {
    await showHome(
      tester,
      events: [],
      error: 'Network error',
    );

    expect(
      find.text('Could not load upcoming events.'),
      findsOneWidget,
    );
  });

  testWidgets('Home events retry button works', (tester) async {
    int retries = 0;

    await showHome(
      tester,
      events: [],
      error: 'Network error',
      onRetry: () {
        retries++;
      },
    );

    final retryButton = find.text('Try Again');

    await tester.ensureVisible(retryButton);
    await tester.pumpAndSettle();

    await tester.tap(retryButton);
    await tester.pump();

    expect(retries, 1);
  });

  testWidgets('Home displays the earliest two supplied events',
      (tester) async {
    Event makeEvent(String id, String title, int day) {
      final start = DateTime(2030, 1, day, 10);

      return Event(
        id: id,
        title: title,
        description: 'Campus activity',
        startAt: start,
        endAt: start.add(const Duration(hours: 1)),
        location: 'Student Center',
        category: EventCategory.social,
        organizerName: 'Student Council',
      );
    }

    final events = [
      makeEvent('3', 'Third Event', 15),
      makeEvent('1', 'First Event', 10),
      makeEvent('2', 'Second Event', 12),
    ];

    await showHome(tester, events: events);

    final cards = tester
        .widgetList<EventCard>(find.byType(EventCard))
        .map((card) => card.event.title)
        .toList();

    expect(cards, ['First Event', 'Second Event']);
    expect(find.text('Third Event'), findsNothing);
  });
}
