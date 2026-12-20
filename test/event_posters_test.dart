import 'package:campusly/models/event.dart';
import 'package:campusly/screens/event_details_screen.dart';
import 'package:campusly/screens/events_screen.dart';
import 'package:campusly/screens/saved_screen.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/compact_event_card.dart';
import 'package:campusly/widgets/event_poster.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _poster = 'https://images.example.com/posters/robotics.png';

/// Monday 7 January 2030, 9:00.
final _now = DateTime(2030, 1, 7, 9);

Event _event(
  String id,
  String title,
  DateTime start, {
  EventCategory category = EventCategory.social,
  String location = 'Student Center',
  String organizer = 'Student Council',
  String? imageUrl,
}) => Event(
  id: id,
  title: title,
  description: 'Campus activity for everyone.',
  startAt: start,
  endAt: start.add(const Duration(hours: 2)),
  location: location,
  category: category,
  organizerName: organizer,
  imageUrl: imageUrl,
);

final _events = [
  _event(
    'robots',
    'Robot Building Night',
    DateTime(2030, 1, 9, 18),
    category: EventCategory.clubs,
    location: 'FENS G032',
    organizer: 'Robotics Club',
    imageUrl: _poster,
  ),
  _event(
    'match',
    'Basketball Match',
    DateTime(2030, 1, 7, 16),
    category: EventCategory.sports,
    location: 'Sports Center',
  ),
  _event(
    'talk',
    'Career Talk',
    DateTime(2030, 1, 8, 11),
    category: EventCategory.academic,
    location: 'FASS 1099',
    organizer: 'Career Center',
  ),
  _event('party', 'Welcome Party', DateTime(2030, 1, 12, 20)),
];

Finder _posterImage() =>
    find.descendant(of: find.byType(EventPoster), matching: find.byType(Image));

void main() {
  late SavedEvents savedEvents;

  setUp(() => savedEvents = SavedEvents());
  tearDown(() => savedEvents.dispose());

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> showEvents(
    WidgetTester tester, {
    List<Event>? events,
    String homeSearchQuery = '',
  }) => pump(
    tester,
    EventsScreen(
      events: events ?? _events,
      savedEvents: savedEvents,
      homeSearchQuery: homeSearchQuery,
      now: _now,
    ),
  );

  Finder featured() => find.textContaining('NEXT UP');

  void setScreen(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  group('EventPoster', () {
    testWidgets('shows the category artwork when there is no image', (
      tester,
    ) async {
      await pump(
        tester,
        SizedBox(
          width: 300,
          height: 160,
          child: EventPoster(event: _events[1]),
        ),
      );

      expect(_posterImage(), findsNothing);
      expect(find.byType(EventCategoryArtwork), findsOneWidget);
      expect(find.text('SPORTS'), findsOneWidget);
      expect(find.byIcon(Icons.sports_basketball_outlined), findsOneWidget);
    });

    testWidgets('a thumbnail shows only the category icon', (tester) async {
      await pump(
        tester,
        Center(
          child: SizedBox.square(
            dimension: 52,
            child: EventPoster(event: _events[2]),
          ),
        ),
      );

      expect(find.byIcon(Icons.school_outlined), findsOneWidget);
      expect(find.text('ACADEMIC'), findsNothing);
    });

    testWidgets('loads the image over the artwork, and falls back to the '
        'artwork when it fails', (tester) async {
      await pump(
        tester,
        SizedBox(
          width: 300,
          height: 160,
          child: EventPoster(
            event: _events[0],
            semanticLabel: 'Poster for Robot Building Night',
          ),
        ),
      );

      // Widget tests cannot load network images, like a broken link.
      expect(_posterImage(), findsOneWidget);
      expect(find.byType(EventCategoryArtwork), findsOneWidget);
      expect(find.text('CLUBS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('only a labelled poster is read by screen readers', (
      tester,
    ) async {
      await pump(
        tester,
        SizedBox(
          width: 300,
          height: 160,
          child: EventPoster(event: _events[0]),
        ),
      );
      Image image() => tester.widget<Image>(_posterImage());
      expect(image().excludeFromSemantics, isTrue);

      await pump(
        tester,
        SizedBox(
          width: 300,
          height: 160,
          child: EventPoster(event: _events[0], semanticLabel: 'Poster'),
        ),
      );
      expect(image().excludeFromSemantics, isFalse);
      expect(image().semanticLabel, 'Poster');
    });
  });

  group('CompactEventCard', () {
    testWidgets('shows when, title and place, opens and saves the event', (
      tester,
    ) async {
      var opened = 0;
      var toggled = 0;
      await pump(
        tester,
        CompactEventCard(
          event: _events[1],
          now: _now,
          onTap: () => opened++,
          onToggleSaved: () => toggled++,
        ),
      );

      expect(find.text('Today · 16:00'), findsOneWidget);
      expect(find.text('Basketball Match'), findsOneWidget);
      expect(find.text('Sports Center'), findsOneWidget);
      expect(find.byType(EventPoster), findsOneWidget);

      await tester.tap(find.text('Basketball Match'));
      await tester.tap(find.byTooltip('Save Basketball Match'));
      expect(opened, 1);
      expect(toggled, 1);
    });

    testWidgets('labels the date for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(
        tester,
        Column(
          children: [
            for (final event in _events.take(3))
              CompactEventCard(event: event, now: _now, onTap: () {}),
          ],
        ),
      );

      expect(find.text('Tomorrow · 11:00'), findsOneWidget);
      expect(find.text('Wed 9 Jan · 18:00'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Today at 16:00')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^Wednesday, 9 January at 18:00')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('has no bookmark without onToggleSaved', (tester) async {
      await pump(
        tester,
        CompactEventCard(event: _events[1], now: _now, onTap: () {}),
      );
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('says when an event is happening now', (tester) async {
      await pump(
        tester,
        CompactEventCard(
          event: _events[1],
          now: DateTime(2030, 1, 7, 17),
          onTap: () {},
        ),
      );
      expect(find.text('Happening now'), findsOneWidget);
    });
  });

  group('Events screen', () {
    testWidgets('features the next event and lists the rest in order', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 1400));
      await showEvents(tester);

      expect(find.text('Events'), findsOneWidget);
      expect(find.text('DISCOVER YOUR CAMPUS'), findsNothing);
      expect(find.text('NEXT UP · TODAY · 16:00'), findsOneWidget);
      // The featured event is not repeated in the list.
      expect(find.text('Basketball Match'), findsOneWidget);
      expect(find.text('More events'), findsOneWidget);
      expect(find.text('4 events'), findsOneWidget);

      final titles = ['Career Talk', 'Robot Building Night', 'Welcome Party'];
      final tops = [
        for (final title in titles) tester.getTopLeft(find.text(title)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.byType(CompactEventCard), findsNWidgets(3));
    });

    testWidgets('the featured card uses the poster of the next event', (
      tester,
    ) async {
      await showEvents(tester, events: [_events[0], _events[3]]);

      expect(featured(), findsOneWidget);
      final posters = tester.widgetList<EventPoster>(find.byType(EventPoster));
      expect(posters.first.event.imageUrl, _poster);
      expect(_posterImage(), findsOneWidget);
    });

    testWidgets('the category filters are one row that scrolls sideways', (
      tester,
    ) async {
      setScreen(tester, const Size(320, 700));
      await showEvents(tester);

      final labels = ['All', 'Academic', 'Social', 'Sports', 'Clubs'];
      final chips = [
        for (final label in labels) find.widgetWithText(ChoiceChip, label),
      ];
      final top = tester.getTopLeft(chips.first).dy;
      for (final chip in chips) {
        expect(tester.getTopLeft(chip).dy, top);
      }
      final row = find.ancestor(
        of: chips.first,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
      );
      expect(row, findsOneWidget);

      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: row, matching: find.byType(Scrollable)),
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      await tester.ensureVisible(chips.last);
      await tester.pumpAndSettle();
      expect(scrollable.position.pixels, greaterThan(0));
      await tester.tap(chips.last);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(chips.last).selected, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a category hides the featured card and filters the list', (
      tester,
    ) async {
      await showEvents(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Clubs'));
      await tester.pumpAndSettle();

      expect(featured(), findsNothing);
      expect(find.text('Results'), findsOneWidget);
      expect(find.text('1 event'), findsOneWidget);
      expect(find.text('Robot Building Night'), findsOneWidget);
      expect(find.text('Basketball Match'), findsNothing);
    });

    testWidgets('searches title, place and organizer', (tester) async {
      await showEvents(tester);

      for (final (query, title) in [
        ('robot', 'Robot Building Night'),
        ('fass', 'Career Talk'),
        ('career center', 'Career Talk'),
      ]) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pumpAndSettle();
        expect(featured(), findsNothing, reason: query);
        expect(find.text(title), findsOneWidget, reason: query);
        expect(find.byType(CompactEventCard), findsOneWidget, reason: query);
      }
    });

    testWidgets('a search from Home starts filtered', (tester) async {
      await showEvents(tester, homeSearchQuery: 'party');

      expect(find.widgetWithText(TextField, 'party'), findsOneWidget);
      expect(featured(), findsNothing);
      expect(find.text('Welcome Party'), findsOneWidget);
      expect(find.text('Basketball Match'), findsNothing);
    });

    testWidgets('no match offers to clear the search and filters', (
      tester,
    ) async {
      await showEvents(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Sports'));
      await tester.enterText(find.byType(TextField), 'chess');
      await tester.pumpAndSettle();

      expect(find.text('No matching events'), findsOneWidget);
      expect(find.text('No Sports event matches "chess".'), findsOneWidget);
      await tester.tap(find.text('Clear search and filters'));
      await tester.pumpAndSettle();

      expect(featured(), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
            .selected,
        isTrue,
      );
      expect(find.widgetWithText(TextField, 'chess'), findsNothing);
    });

    testWidgets('saves from the featured card and from a row', (tester) async {
      setScreen(tester, const Size(390, 1400));
      await showEvents(tester);

      await tester.tap(find.byTooltip('Save Basketball Match'));
      await tester.tap(find.byTooltip('Save Career Talk'));
      await tester.pumpAndSettle();

      expect(savedEvents.isSaved('match'), isTrue);
      expect(savedEvents.isSaved('talk'), isTrue);
      expect(find.byTooltip('Unsave Basketball Match'), findsOneWidget);
      expect(find.byTooltip('Unsave Career Talk'), findsOneWidget);
    });

    testWidgets('opens the details from the featured card and a row', (
      tester,
    ) async {
      setScreen(tester, const Size(390, 1400));
      await showEvents(tester);

      for (final title in ['Basketball Match', 'Career Talk']) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(find.byType(EventDetailsScreen), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('wide screens show the rows in two columns', (tester) async {
      setScreen(tester, const Size(1024, 1200));
      await showEvents(tester);

      final talk = tester.getTopLeft(find.text('Career Talk'));
      final robots = tester.getTopLeft(find.text('Robot Building Night'));
      expect(talk.dy, robots.dy);
      expect(robots.dx, greaterThan(talk.dx));
    });

    for (final (name, size, scale) in [
      ('a small phone', const Size(320, 568), 1.0),
      ('large text', const Size(390, 844), 2.0),
    ]) {
      testWidgets('fits on $name', (tester) async {
        setScreen(tester, size, textScale: scale);
        await showEvents(tester);
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView), const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Event details', () {
    Future<void> showDetails(WidgetTester tester, Event event) => pump(
      tester,
      EventDetailsScreen(event: event, savedEvents: savedEvents),
    );

    testWidgets('shows the poster and the event information', (tester) async {
      await showDetails(tester, _events[0]);

      final poster = tester.widget<Image>(_posterImage());
      expect(poster.semanticLabel, 'Poster for Robot Building Night');
      expect(find.text('Clubs'), findsOneWidget);
      expect(find.text('Robot Building Night'), findsOneWidget);
      expect(find.text('By Robotics Club'), findsOneWidget);
      expect(find.text('Wednesday, 9 January 2030'), findsOneWidget);
      expect(find.text('18:00–20:00'), findsOneWidget);
      expect(find.text('FENS G032'), findsOneWidget);
      expect(find.text('Campus activity for everyone.'), findsOneWidget);
      expect(find.text('Event Details'), findsNothing);
    });

    testWidgets('uses the category artwork without a poster', (tester) async {
      await showDetails(tester, _events[2]);

      expect(_posterImage(), findsNothing);
      expect(find.byType(EventCategoryArtwork), findsOneWidget);
      // The category is written once, below the artwork.
      expect(find.text('ACADEMIC'), findsNothing);
      expect(find.text('Academic'), findsOneWidget);
    });

    testWidgets('shows the end date when the event ends on another day', (
      tester,
    ) async {
      final start = DateTime(2030, 1, 12, 22);
      await showDetails(
        tester,
        _events[3].copyWith(
          startAt: start,
          endAt: start.add(const Duration(hours: 4)),
        ),
      );

      expect(find.text('22:00 – Sun 13 Jan, 02:00'), findsOneWidget);
    });

    testWidgets('saves and unsaves the event', (tester) async {
      await showDetails(tester, _events[1]);

      await tester.ensureVisible(find.text('Save event'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save event'));
      await tester.pumpAndSettle();
      expect(savedEvents.isSaved('match'), isTrue);
      expect(find.text('Remove from saved'), findsOneWidget);

      await tester.tap(find.text('Remove from saved'));
      await tester.pumpAndSettle();
      expect(savedEvents.isSaved('match'), isFalse);
      expect(find.text('Save event'), findsOneWidget);
    });

    testWidgets('keeps the reminder preview', (tester) async {
      await showDetails(tester, _events[1]);

      await tester.ensureVisible(find.text('Set reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set reminder'));
      await tester.pumpAndSettle();
      expect(find.text('Reminder Preview'), findsOneWidget);
    });

    for (final (name, size, scale) in [
      ('a small phone', const Size(320, 568), 1.0),
      ('large text', const Size(390, 844), 2.0),
      ('a tablet', const Size(1024, 1366), 1.0),
    ]) {
      testWidgets('fits on $name', (tester) async {
        setScreen(tester, size, textScale: scale);
        await showDetails(tester, _events[0]);
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView), const Offset(0, -2000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('saved events show their poster', (tester) async {
    savedEvents
      ..toggle('robots')
      ..toggle('talk');
    await pump(
      tester,
      SavedScreen(
        events: _events,
        savedEvents: savedEvents,
        onExploreEvents: () {},
      ),
    );

    final posters = tester.widgetList<EventPoster>(find.byType(EventPoster));
    // Saved events are listed by date.
    expect(posters.map((poster) => poster.event.id), ['talk', 'robots']);
    expect(_posterImage(), findsOneWidget);
    expect(find.text('ACADEMIC'), findsOneWidget);
    expect(find.text('Remove'), findsNWidgets(2));
  });
}
