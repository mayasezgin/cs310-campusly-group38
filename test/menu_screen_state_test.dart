import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campusly/models/menu.dart';
import 'package:campusly/screens/menu_screen.dart';
import 'package:campusly/theme/app_theme.dart';

/// Monday 7 January 2030, 9:00.
final _now = DateTime(2030, 1, 7, 9);

Menu _menu(
  DateTime date, {
  List<MenuItem> lunch = const [],
  List<MenuItem> dinner = const [],
}) => Menu(date: date, lunch: lunch, dinner: dinner);

void main() {
  Future<void> pumpMenu(
    WidgetTester tester, {
    List<Menu> menus = const [],
    bool isLoading = false,
    String? loadError,
    VoidCallback? onRetry,
    MenuRangeLoader? loadMenus,
    Size size = const Size(390, 844),
    double textScale = 1,
    DateTime? now,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MenuScreen(
            menus: menus,
            isLoading: isLoading,
            loadError: loadError,
            onRetry: onRetry,
            loadMenus: loadMenus,
            now: now ?? _now,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Checks that the header, the date strip and the selected day stay.
  void expectFrame() {
    expect(find.text('Dining'), findsOneWidget);
    expect(find.byTooltip('Choose a date'), findsOneWidget);
    for (final weekday in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) {
      expect(find.text(weekday), findsOneWidget, reason: weekday);
    }
  }

  Finder inCalendar(String day) => find.descendant(
    of: find.byType(DatePickerDialog),
    matching: find.text(day),
  );

  Future<void> pickOnCalendar(WidgetTester tester, String day) async {
    await tester.tap(find.byTooltip('Choose a date'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a menu date'), findsOneWidget);
    await tester.tap(inCalendar(day));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    // Not pumpAndSettle: a week still loading shows a spinning indicator.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  final today = _menu(
    DateTime(2030, 1, 7),
    lunch: const [
      MenuItem(name: 'Grilled Chicken', category: 'Main Course'),
      MenuItem(name: 'Lentil Soup', category: 'Soup'),
      MenuItem(name: 'Rice Pilaf', category: 'Side'),
    ],
    dinner: const [MenuItem(name: 'Vegetable Soup', category: 'Soup')],
  );
  final wednesday = _menu(
    DateTime(2030, 1, 9),
    lunch: const [MenuItem(name: 'Baked Fish', category: 'Main Course')],
    dinner: const [MenuItem(name: 'Pasta Bake', category: 'Main Course')],
  );

  group('states', () {
    testWidgets('Menu screen shows loading state', (tester) async {
      await pumpMenu(tester, isLoading: true);

      // Both meal panels keep their place, with placeholder dishes.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel('Loading lunch menu'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading dinner menu'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expectFrame();
    });

    testWidgets('Menu screen handles empty menu data', (tester) async {
      await pumpMenu(tester);

      // The header, dates and both meals stay, each saying it is empty.
      expectFrame();
      expect(find.text('Monday, 7 January'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(
        find.text('No lunch menu published for this day.'),
        findsOneWidget,
      );
      expect(
        find.text('No dinner menu published for this day.'),
        findsOneWidget,
      );
    });

    testWidgets('Menu screen displays loading errors', (tester) async {
      await pumpMenu(tester, loadError: 'Network error');

      expect(find.text('Could not load the cafeteria menu'), findsOneWidget);
      expect(find.text('Network error'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.text('Lunch'), findsNothing);
      expectFrame();
    });

    testWidgets('Menu screen retry button works', (tester) async {
      var retryCount = 0;
      await pumpMenu(
        tester,
        loadError: 'Network error',
        onRetry: () => retryCount++,
      );

      await tester.tap(find.text('Try Again'));
      await tester.pump();

      expect(retryCount, 1);
    });
  });

  group('meals', () {
    testWidgets('Menu screen displays supplied menu records', (tester) async {
      await pumpMenu(tester, menus: [today]);

      expect(find.text('Dining'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Grilled Chicken'), findsOneWidget);
      expect(find.text('Vegetable Soup'), findsOneWidget);

      // The old decorative texts are gone.
      for (final text in [
        'Cafeteria Menu',
        'FRESH ON CAMPUS',
        'Fresh meals at the main cafeteria.',
        'Explore the week',
        'NEXT 7 DAYS',
        'Midday selection',
        'Evening selection',
      ]) {
        expect(find.text(text), findsNothing, reason: text);
      }
    });

    testWidgets('a dish shows its category on the left of its name', (
      tester,
    ) async {
      await pumpMenu(tester, menus: [today]);

      final category = tester.getRect(find.text('Main Course'));
      final name = tester.getRect(find.text('Grilled Chicken'));
      expect(category.right, lessThan(name.left));
      // On the same line: the smaller category sits within the name's line.
      expect(category.top, greaterThanOrEqualTo(name.top));
      expect(category.bottom, lessThanOrEqualTo(name.bottom));
    });

    testWidgets('dishes share one white list with dividers between them', (
      tester,
    ) async {
      await pumpMenu(tester, menus: [today]);

      // Three lunch dishes need two dividers, one dinner dish none.
      expect(find.byType(Divider), findsNWidgets(2));
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('a meal without dishes says so', (tester) async {
      await pumpMenu(
        tester,
        menus: [
          _menu(
            DateTime(2030, 1, 7),
            lunch: const [MenuItem(name: 'Lentil Soup', category: 'Soup')],
          ),
        ],
      );

      expect(find.text('Lentil Soup'), findsOneWidget);
      expect(find.text('No lunch menu published for this day.'), findsNothing);
      expect(
        find.text('No dinner menu published for this day.'),
        findsOneWidget,
      );
    });

    testWidgets('screen readers hear a dish as one item', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpMenu(tester, menus: [today]);

      expect(
        find.bySemanticsLabel(RegExp(r'^Soup\s+Lentil Soup$')),
        findsOneWidget,
      );
      semantics.dispose();
    });
  });

  group('date strip', () {
    testWidgets('shows seven days from today, with today selected', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpMenu(tester, menus: [today]);

      expectFrame();
      for (var day = 7; day <= 13; day++) {
        expect(find.text('$day'), findsOneWidget, reason: '$day');
      }
      expect(find.bySemanticsLabel('Today, Monday, 7 January'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Today, Monday, 7 January')),
        isSemantics(isSelected: true, isButton: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Wednesday, 9 January')),
        isSemantics(isSelected: false, isButton: true),
      );
      expect(find.text('Today'), findsNothing);
      semantics.dispose();
    });

    testWidgets('selecting a day shows its menu', (tester) async {
      await pumpMenu(tester, menus: [today, wednesday]);

      await tester.tap(find.text('9'));
      await tester.pumpAndSettle();

      expect(find.text('Wednesday, 9 January'), findsOneWidget);
      expect(find.text('Baked Fish'), findsOneWidget);
      expect(find.text('Pasta Bake'), findsOneWidget);
      expect(find.text('Grilled Chicken'), findsNothing);

      // A day without a menu keeps both meals with empty messages.
      await tester.tap(find.text('10'));
      await tester.pumpAndSettle();
      expect(find.text('Thursday, 10 January'), findsOneWidget);
      expect(find.text('Baked Fish'), findsNothing);
      expect(
        find.text('No lunch menu published for this day.'),
        findsOneWidget,
      );

      // Today goes back.
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('Monday, 7 January'), findsOneWidget);
      expect(find.text('Grilled Chicken'), findsOneWidget);
      expect(find.text('Today'), findsNothing);
    });

    testWidgets('a day in another year shows the year', (tester) async {
      await pumpMenu(tester, now: DateTime(2030, 12, 29, 9));

      expect(find.text('Sunday, 29 December'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pumpAndSettle();
      expect(find.text('Thursday, 2 January 2031'), findsOneWidget);
    });

    for (final width in [360.0, 390.0, 430.0]) {
      testWidgets('all seven days fit on a ${width.toInt()} wide phone', (
        tester,
      ) async {
        await pumpMenu(tester, menus: [today], size: Size(width, 800));

        final mon = tester.getRect(find.text('Mon'));
        for (final weekday in ['Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) {
          final rect = tester.getRect(find.text(weekday));
          expect(rect.top, mon.top, reason: weekday);
          expect(rect.right, lessThanOrEqualTo(width), reason: weekday);
        }
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is SingleChildScrollView &&
                widget.scrollDirection == Axis.horizontal,
          ),
          findsNothing,
        );
      });
    }

    for (final (name, size, scale) in [
      ('a small phone', const Size(320, 568), 1.0),
      ('large text', const Size(390, 844), 2.0),
    ]) {
      testWidgets('the days scroll sideways on $name', (tester) async {
        await pumpMenu(
          tester,
          menus: [today, wednesday],
          size: size,
          textScale: scale,
        );

        final strip = find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        );
        expect(strip, findsOneWidget);
        expect(tester.takeException(), isNull);

        // A day picked off screen is scrolled into view.
        await tester.dragUntilVisible(
          find.text('13'),
          strip,
          const Offset(-80, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('13'));
        await tester.pumpAndSettle();
        expect(find.text('Sunday, 13 January'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('calendar', () {
    testWidgets('a later day loads its week and shows its menu', (
      tester,
    ) async {
      final requests = <(DateTime, DateTime)>[];
      final week = StreamController<List<Menu>>();
      addTearDown(week.close);

      await pumpMenu(
        tester,
        menus: [today],
        loadMenus: (from, to) {
          requests.add((from, to));
          return week.stream;
        },
      );
      await pickOnCalendar(tester, '17');

      // The strip moves to the week with that day, starting a week after
      // today.
      expect(requests, [(DateTime(2030, 1, 14), DateTime(2030, 1, 20))]);
      for (var day = 14; day <= 20; day++) {
        expect(find.text('$day'), findsOneWidget, reason: '$day');
      }
      expect(find.text('Thursday, 17 January'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading lunch menu'), findsOneWidget);
      expectFrame();

      week.add([
        _menu(
          DateTime(2030, 1, 17),
          lunch: const [MenuItem(name: 'Chickpea Stew', category: 'Main')],
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Chickpea Stew'), findsOneWidget);
      expect(
        find.text('No dinner menu published for this day.'),
        findsOneWidget,
      );

      // Another day in that week uses the same request.
      await tester.tap(find.text('18'));
      await tester.pumpAndSettle();
      expect(find.text('Friday, 18 January'), findsOneWidget);
      expect(requests, hasLength(1));

      // Today goes back to the loaded week.
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Grilled Chicken'), findsOneWidget);
      expect(requests, hasLength(1));
    });

    testWidgets('a day in the current week only moves the selection', (
      tester,
    ) async {
      var requests = 0;
      await pumpMenu(
        tester,
        menus: [today, wednesday],
        loadMenus: (from, to) {
          requests++;
          return Stream.value(const []);
        },
      );
      await pickOnCalendar(tester, '9');

      expect(requests, 0);
      expect(find.text('Wednesday, 9 January'), findsOneWidget);
      expect(find.text('Baked Fish'), findsOneWidget);
    });

    testWidgets('a failed week shows the error and loads again', (
      tester,
    ) async {
      var requests = 0;
      await pumpMenu(
        tester,
        menus: [today],
        loadMenus: (from, to) {
          requests++;
          if (requests == 1) return Stream.error(StateError('offline'));
          return Stream.value([
            _menu(
              DateTime(2030, 1, 17),
              dinner: const [MenuItem(name: 'Pasta Bake', category: 'Main')],
            ),
          ]);
        },
      );
      await pickOnCalendar(tester, '17');

      expect(find.text('Could not load the cafeteria menu'), findsOneWidget);
      expectFrame();
      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      expect(requests, 2);
      expect(find.text('Pasta Bake'), findsOneWidget);
    });

    testWidgets('without a loader, later days come from the given menus', (
      tester,
    ) async {
      await pumpMenu(
        tester,
        menus: [
          today,
          _menu(
            DateTime(2030, 1, 17),
            lunch: const [MenuItem(name: 'Chickpea Stew', category: 'Main')],
          ),
        ],
      );
      await pickOnCalendar(tester, '17');

      expect(find.text('Thursday, 17 January'), findsOneWidget);
      expect(find.text('Chickpea Stew'), findsOneWidget);
    });

    testWidgets('the calendar starts today and cannot go back', (tester) async {
      await pumpMenu(tester, menus: [today]);
      await tester.tap(find.byTooltip('Choose a date'));
      await tester.pumpAndSettle();

      // Days before today are disabled in the calendar, so tapping one
      // keeps today picked.
      await tester.tap(inCalendar('3'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('Mon, Jan 7'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Monday, 7 January'), findsOneWidget);
    });
  });

  group('layout', () {
    testWidgets('lunch and dinner stack on a phone', (tester) async {
      await pumpMenu(tester, menus: [today]);

      final lunch = tester.getRect(find.text('Lunch'));
      final dinner = tester.getRect(find.text('Dinner'));
      expect(dinner.top, greaterThan(lunch.bottom));
      expect(dinner.left, lunch.left);
    });

    testWidgets('lunch and dinner sit side by side on a tablet', (
      tester,
    ) async {
      await pumpMenu(tester, menus: [today], size: const Size(1024, 1366));

      final lunch = tester.getRect(find.text('Lunch'));
      final dinner = tester.getRect(find.text('Dinner'));
      expect(dinner.top, lunch.top);
      expect(dinner.left, greaterThan(lunch.right));

      // The date strip keeps a phone-like width.
      final sun = tester.getRect(find.text('Sun'));
      expect(sun.right, lessThan(600));
    });

    testWidgets('dishes stack their category above the name with very '
        'large text', (tester) async {
      await pumpMenu(tester, menus: [today], textScale: 2);

      final category = tester.getRect(find.text('Main Course'));
      final name = tester.getRect(find.text('Grilled Chicken'));
      expect(name.top, greaterThan(category.bottom - 1));
      expect(name.left, category.left);
    });

    for (final (name, size, scale) in [
      ('a small phone', const Size(320, 568), 1.0),
      ('a small phone with large text', const Size(320, 568), 2.0),
      ('a phone with large text', const Size(390, 844), 1.5),
      ('a tablet', const Size(1024, 1366), 1.0),
    ]) {
      testWidgets('nothing overflows on $name', (tester) async {
        await pumpMenu(tester, menus: [today], size: size, textScale: scale);
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Vegetable Soup'), findsOneWidget);
      });
    }

    testWidgets('the calendar button and days are large enough to tap', (
      tester,
    ) async {
      await pumpMenu(tester, menus: [today], size: const Size(360, 800));

      final calendar = tester.getSize(find.byTooltip('Choose a date'));
      expect(calendar.width, greaterThanOrEqualTo(48));
      expect(calendar.height, greaterThanOrEqualTo(48));

      final day = tester.getSize(
        find.ancestor(of: find.text('9'), matching: find.byType(InkWell)),
      );
      expect(day.width, greaterThanOrEqualTo(44));
      expect(day.height, greaterThanOrEqualTo(48));
    });
  });
}
