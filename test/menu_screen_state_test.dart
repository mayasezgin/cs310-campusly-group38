
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campusly/models/menu.dart';
import 'package:campusly/screens/menu_screen.dart';

void main() {
  testWidgets('Menu screen shows loading state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuScreen(isLoading: true),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading cafeteria menu...'), findsOneWidget);
  });

  testWidgets('Menu screen handles empty menu data', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuScreen(menus: []),
        ),
      ),
    );

    expect(
      find.text('No cafeteria menu available yet.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
  });

  testWidgets('Menu screen displays loading errors', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MenuScreen(
            menus: [],
            loadError: 'Network error',
          ),
        ),
      ),
    );

    expect(find.text('Could not load cafeteria menu.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('Menu screen retry button works', (tester) async {
    int retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuScreen(
            menus: const [],
            loadError: 'Network error',
            onRetry: () {
              retryCount++;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Try Again'));
    await tester.pump();

    expect(retryCount, 1);
  });

  testWidgets('Menu screen displays supplied menu records', (tester) async {
    final today = DateTime.now();

    final menus = [
      Menu(
        date: today,
        lunch: [
          const MenuItem(
            name: 'Grilled Chicken',
            category: 'Main Course',
          ),
        ],
        dinner: [
          const MenuItem(
            name: 'Vegetable Soup',
            category: 'Soup',
          ),
        ],
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MenuScreen(menus: menus),
        ),
      ),
    );

    expect(find.text('Cafeteria Menu'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Grilled Chicken'), findsOneWidget);
    expect(find.text('Vegetable Soup'), findsOneWidget);
  });
}
