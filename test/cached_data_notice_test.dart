import 'package:campusly/widgets/cached_data_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const warning = 'Showing saved data. Some information may be out of date.';

Widget testApp({required bool isStale, VoidCallback? onRetry}) => MaterialApp(
  home: Scaffold(
    body: CachedDataNotice(isStale: isStale, onRetry: onRetry),
  ),
);

void main() {
  testWidgets('shows a warning when cached data may be stale', (tester) async {
    await tester.pumpWidget(testApp(isStale: true));

    expect(find.text(warning), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('hides the warning for fresh data', (tester) async {
    await tester.pumpWidget(testApp(isStale: false));

    expect(find.text(warning), findsNothing);
    expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);
  });

  testWidgets('calls the supplied retry action', (tester) async {
    var retries = 0;
    await tester.pumpWidget(testApp(isStale: true, onRetry: () => retries++));

    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });
}
