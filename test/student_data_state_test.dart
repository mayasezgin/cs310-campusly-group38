
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campusly/widgets/student_data_state.dart';

void main() {
  testWidgets('Loading state shows a progress indicator', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StudentDataStateView.loading(
            message: 'Loading campus events...',
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Loading campus events...'), findsOneWidget);
  });

  testWidgets('Empty state displays an informative message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StudentDataStateView.empty(
            message: 'No campus events available yet.',
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.text('No campus events available yet.'), findsOneWidget);
  });

  testWidgets('Error state displays a working retry button', (tester) async {
    int retryCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudentDataStateView.error(
            message: 'Could not load campus events.',
            onRetry: () {
              retryCount++;
            },
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Could not load campus events.'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    await tester.tap(find.text('Try Again'));

    expect(retryCount, 1);
  });
}
