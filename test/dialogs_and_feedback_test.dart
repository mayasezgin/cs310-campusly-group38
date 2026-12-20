import 'package:campusly/data/sample_menus.dart';
import 'package:campusly/main.dart';
import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/models/user_profile.dart';
import 'package:campusly/screens/club/club_dashboard_screen.dart';
import 'package:campusly/screens/community/community_widgets.dart';
import 'package:campusly/screens/community/showcase_form_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/state/menu_provider.dart';
import 'package:campusly/state/saved_events.dart';
import 'package:campusly/state/user_preferences.dart';
import 'package:campusly/theme/app_colors.dart';
import 'package:campusly/theme/app_spacing.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/theme/club_theme.dart';
import 'package:campusly/widgets/bottom_action_bar.dart';
import 'package:campusly/widgets/confirmation_dialog.dart';
import 'package:campusly/widgets/feedback_snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_menu_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// Sets the screen to [size] at [textScale], with [bottomPadding] for the
/// home indicator, until the test ends.
void _useScreen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  double bottomPadding = 0,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding(bottom: bottomPadding);
  tester.view.viewPadding = FakeViewPadding(bottom: bottomPadding);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// WCAG contrast ratio between two opaque colors.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

/// A page with an Open button that runs [onOpen] with its context.
Widget _launcher(Future<void> Function(BuildContext context) onOpen) =>
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => onOpen(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

ScaffoldMessengerState _messenger(WidgetTester tester) =>
    tester.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first);

void main() {
  group('confirmation dialog', () {
    Future<Future<bool?> Function()> confirmFrom(
      WidgetTester tester, {
      String confirmLabel = 'Delete',
      String message = '"Robot Night" will be removed for all students.',
      bool destructive = true,
    }) async {
      bool? result;
      await tester.pumpWidget(
        _launcher((context) async {
          result = await confirmAction(
            context,
            title: 'Delete event?',
            message: message,
            confirmLabel: confirmLabel,
            destructive: destructive,
          );
        }),
      );
      return () async => result;
    }

    testWidgets('confirms only with the confirming button', (tester) async {
      final result = await confirmFrom(tester);

      // Cancel.
      await _open(tester);
      expect(find.text('Delete event?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await result(), isFalse);
      expect(find.text('Delete event?'), findsNothing);

      // A tap outside.
      await _open(tester);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(await result(), isFalse);
      expect(find.byType(CampuslyDialog), findsNothing);

      // The system back button.
      await _open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await result(), isFalse);
      expect(find.byType(CampuslyDialog), findsNothing);

      // Delete.
      await _open(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(await result(), isTrue);
    });

    testWidgets('a destructive action is an accessible red', (tester) async {
      await confirmFrom(tester);
      await _open(tester);

      final delete = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Delete'),
      );
      final background = delete.style!.backgroundColor!.resolve({})!;
      final foreground = delete.style!.foregroundColor!.resolve({})!;
      expect(background, AppColors.error);
      expect(_contrast(background, foreground), greaterThanOrEqualTo(4.5));
      expect(
        tester.widget<Icon>(find.byIcon(Icons.delete_outline)).color,
        AppColors.errorTone.foreground,
      );
      // Cancel is the quieter outlined button.
      expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsOneWidget);
    });

    testWidgets('other actions use the Campusly green', (tester) async {
      await confirmFrom(tester, confirmLabel: 'Save', destructive: false);
      await _open(tester);

      final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Save'),
      );
      expect(save.style, isNull);
      expect(
        tester
            .widget<Material>(
              find.descendant(
                of: find.widgetWithText(FilledButton, 'Save'),
                matching: find.byType(Material),
              ),
            )
            .color,
        AppColors.primary,
      );
    });

    testWidgets('has the dialog corner radius and a centered title', (
      tester,
    ) async {
      await confirmFrom(tester);
      await _open(tester);

      final dialog = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(
        (dialog.shape! as RoundedRectangleBorder).borderRadius,
        const BorderRadius.all(Radius.circular(AppRadius.dialog)),
      );
      final title = tester.getCenter(find.text('Delete event?'));
      final dialogBox = tester.getRect(find.byType(Dialog));
      expect(title.dx, moreOrLessEquals(dialogBox.center.dx, epsilon: 1));
    });

    testWidgets('buttons sit side by side when they fit', (tester) async {
      _useScreen(tester);
      await confirmFrom(tester);
      await _open(tester);

      final cancel = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Cancel'),
      );
      final delete = tester.getRect(
        find.widgetWithText(FilledButton, 'Delete'),
      );
      expect(cancel.top, delete.top);
      expect(cancel.right, lessThan(delete.left));
      expect(cancel.width, delete.width);
      expect(cancel.height, greaterThanOrEqualTo(48));
    });

    testWidgets('buttons stack on a small phone with large text', (
      tester,
    ) async {
      _useScreen(tester, size: const Size(320, 568), textScale: 2);
      await confirmFrom(
        tester,
        confirmLabel: 'Withdraw',
        message:
            'Your request to join "A very long collaboration title that '
            'goes on" will be removed. ${'This explains it again. ' * 6}',
      );
      await _open(tester);

      expect(tester.takeException(), isNull);
      final cancel = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Cancel'),
      );
      final confirm = tester.getRect(
        find.widgetWithText(FilledButton, 'Withdraw'),
      );
      // The confirming button on top, both full width, both on screen.
      expect(confirm.bottom, lessThanOrEqualTo(cancel.top));
      expect(confirm.width, cancel.width);
      expect(cancel.bottom, lessThanOrEqualTo(568));
      // The long message scrolls above them.
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      expect(find.byType(CampuslyDialog), findsNothing);
    });

    testWidgets('is never wider than 400 on a tablet', (tester) async {
      _useScreen(tester, size: const Size(1024, 1366));
      await confirmFrom(tester);
      await _open(tester);

      final card = find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first;
      expect(tester.getSize(card).width, CampuslyDialog.maxWidth);
      expect(tester.getCenter(card).dx, 512);
    });

    testWidgets('confirmDestructive keeps its contract and icon', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        _launcher((context) async {
          result = await confirmDestructive(
            context,
            title: 'Log out?',
            message: 'You can keep browsing Campusly without an account.',
            confirmLabel: 'Log Out',
            icon: Icons.logout,
          );
        }),
      );
      await _open(tester);

      expect(find.byIcon(Icons.logout), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);

      await _open(tester);
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('a message dialog closes only with its button', (tester) async {
      var closed = false;
      await tester.pumpWidget(
        _launcher((context) async {
          await showConfirmationDialog(
            context,
            title: 'Event Created',
            message: '"Robot Night" has been published.',
            buttonLabel: 'Back to Dashboard',
          );
          closed = true;
        }),
      );
      await _open(tester);

      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Event Created'), findsOneWidget);

      await tester.tap(find.text('Back to Dashboard'));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      expect(find.text('Event Created'), findsNothing);
    });
  });

  group('feedback', () {
    testWidgets('every kind is readable, with its own icon and color', (
      tester,
    ) async {
      for (final kind in FeedbackKind.values) {
        expect(
          _contrast(kind.background, AppColors.surface),
          greaterThanOrEqualTo(4.5),
          reason: '${kind.name} text',
        );
        expect(
          _contrast(kind.background, kind.actionColor),
          greaterThanOrEqualTo(4.5),
          reason: '${kind.name} action',
        );
      }
      expect(FeedbackKind.success.background, AppColors.onSuccess);
      expect(FeedbackKind.error.background, AppColors.error);
      expect(FeedbackKind.warning.background, AppColors.onNotices);
      expect(FeedbackKind.info.background, AppColors.primary);

      await tester.pumpWidget(_launcher((context) async {}));
      for (final kind in FeedbackKind.values) {
        _messenger(tester).showFeedback('A ${kind.name} message', kind: kind);
        await tester.pumpAndSettle();

        final bar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(bar.backgroundColor, kind.background, reason: kind.name);
        expect(bar.behavior, SnackBarBehavior.floating);
        expect(
          (bar.shape! as RoundedRectangleBorder).borderRadius,
          const BorderRadius.all(Radius.circular(AppRadius.control)),
        );
        expect(find.byIcon(kind.icon), findsOneWidget, reason: kind.name);
        expect(
          tester.widget<Text>(find.text('A ${kind.name} message')).style!.color,
          AppColors.surface,
        );
      }
    });

    testWidgets('errors and warnings say their kind to screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_launcher((context) async {}));
      _messenger(
        tester,
      ).showFeedback('No connection.', kind: FeedbackKind.error);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp(r'^Error\s+No connection\.')),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('the same message is not shown twice', (tester) async {
      await tester.pumpWidget(_launcher((context) async {}));
      final messenger = _messenger(tester);

      messenger.showFeedback('Project deleted.', kind: FeedbackKind.success);
      await tester.pumpAndSettle();
      messenger.showFeedback('Project deleted.', kind: FeedbackKind.success);
      await tester.pumpAndSettle();
      expect(find.text('Project deleted.'), findsOneWidget);

      // It times out once, and nothing waits behind it.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      // After it is gone, it can show again.
      messenger.showFeedback('Project deleted.', kind: FeedbackKind.success);
      await tester.pumpAndSettle();
      expect(find.text('Project deleted.'), findsOneWidget);
    });

    testWidgets('a new message replaces the current one without a queue', (
      tester,
    ) async {
      await tester.pumpWidget(_launcher((context) async {}));
      final messenger = _messenger(tester);

      messenger
        ..showFeedback('First.')
        ..showFeedback('Second.', kind: FeedbackKind.warning)
        ..showFeedback('Third.', kind: FeedbackKind.error);
      await tester.pumpAndSettle();
      expect(find.text('Third.'), findsOneWidget);
      expect(find.text('First.'), findsNothing);
      expect(find.text('Second.'), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('keeps an action such as Log in', (tester) async {
      var actions = 0;
      await tester.pumpWidget(_launcher((context) async {}));
      _messenger(tester).showFeedback(
        'Log in with a student account to continue.',
        kind: FeedbackKind.warning,
        actionLabel: 'Log in',
        onAction: () => actions++,
      );
      await tester.pumpAndSettle();

      final action = tester.widget<SnackBarAction>(find.byType(SnackBarAction));
      expect(action.textColor, FeedbackKind.warning.actionColor);
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(actions, 1);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      _useScreen(tester, size: const Size(320, 568), textScale: 2);
      await tester.pumpWidget(_launcher((context) async {}));
      _messenger(tester).showFeedback(
        'Log in with a student account to continue.',
        kind: FeedbackKind.warning,
        actionLabel: 'Log in',
        onAction: () {},
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final bar = tester.getRect(find.byType(SnackBar));
      expect(bar.left, greaterThanOrEqualTo(0));
      expect(bar.right, lessThanOrEqualTo(320));
      expect(bar.bottom, lessThanOrEqualTo(568));
    });

    testWidgets('stays above the home indicator', (tester) async {
      _useScreen(tester, bottomPadding: 34);
      await tester.pumpWidget(_launcher((context) async {}));
      _messenger(tester).showFeedback('You have been logged out.');
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(SnackBar)).bottom,
        lessThanOrEqualTo(844 - 34),
      );
    });

    testWidgets('floats above the bottom navigation', (tester) async {
      _useScreen(tester);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ClubAuthProvider>(
              create: (_) => ClubAuthProvider(FakeAuthService()),
            ),
            ...communityProviders(
              showcases: FakeShowcaseRepository([]),
              collaborations: FakeCollaborationRepository(),
            ),
            ChangeNotifierProvider(create: (_) => SavedEvents()),
            ChangeNotifierProvider(create: (_) => UserPreferences()),
            ChangeNotifierProvider(
              create: (_) => EventProvider(FakeEventRepository()),
            ),
            ChangeNotifierProvider(
              create: (_) => MenuProvider(FakeMenuRepository(sampleMenus())),
            ),
          ],
          child: const CampuslyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // A guest asks to share a project.
      await tester.tap(find.text('Community'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Share Project'));
      await tester.pumpAndSettle();

      expect(find.text('Log in'), findsOneWidget);
      expect(
        tester.getRect(find.byType(SnackBar)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(NavigationBar)).top),
      );
    });

    for (final keyboard in [0.0, 300.0]) {
      testWidgets('floats above a form submit button with ${keyboard.toInt()} '
          'of keyboard', (tester) async {
        _useScreen(tester);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<ClubAuthProvider>(
                create: (_) =>
                    ClubAuthProvider(FakeAuthService(signedIn: studentAda)),
              ),
              ...communityProviders(
                showcases: FakeShowcaseRepository([]),
                collaborations: FakeCollaborationRepository(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const ShowcaseFormScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.widgetWithText(FilledButton, 'Share Project'));
        await tester.pumpAndSettle();

        expect(find.text('Please fix the errors above.'), findsOneWidget);
        final snack = tester.getRect(find.byType(SnackBar));
        final bar = tester.getRect(find.byType(BottomActionBar));
        expect(snack.bottom, lessThanOrEqualTo(bar.top));
        expect(bar.bottom, 844 - keyboard);
        expect(
          tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
          FeedbackKind.warning.background,
        );
      });
    }

    testWidgets('floats above the Club Dashboard buttons', (tester) async {
      _useScreen(tester);
      const club = ClubAccount(
        uid: 'club-chess',
        email: 'chess@university.edu',
        clubName: 'Chess Club',
        emailVerified: true,
        role: UserRole.club,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ClubAuthProvider>(
              create: (_) => ClubAuthProvider(FakeAuthService(signedIn: club)),
            ),
            ChangeNotifierProvider(
              create: (_) => EventProvider(FakeEventRepository()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ClubTheme(child: ClubDashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      _messenger(
        tester,
      ).showFeedback('Event deleted.', kind: FeedbackKind.success);
      await tester.pumpAndSettle();

      final snack = tester.getRect(find.byType(SnackBar));
      expect(
        snack.bottom,
        lessThanOrEqualTo(
          tester.getRect(find.text('Create Your First Event')).top,
        ),
      );
      expect(find.text('Log Out'), findsOneWidget);
    });
  });

  group('club dashboard', () {
    testWidgets('event removal still asks first with the shared dialog', (
      tester,
    ) async {
      const club = ClubAccount(
        uid: 'club-chess',
        email: 'chess@university.edu',
        clubName: 'Chess Club',
        emailVerified: true,
        role: UserRole.club,
      );
      final events = FakeEventRepository([
        Event(
          id: 'chess-1',
          title: 'Chess Tournament',
          description: 'A friendly tournament.',
          startAt: DateTime(2030, 3, 10, 18),
          endAt: DateTime(2030, 3, 10, 20),
          location: 'FASS 1081',
          category: EventCategory.clubs,
          organizerName: 'Chess Club',
          ownerId: 'club-chess',
        ),
      ]);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ClubAuthProvider>(
              create: (_) => ClubAuthProvider(FakeAuthService(signedIn: club)),
            ),
            ChangeNotifierProvider(create: (_) => EventProvider(events)),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ClubTheme(child: ClubDashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chess Tournament'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(CampuslyDialog), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(await events.getEvent('chess-1'), isNull);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        FeedbackKind.success.background,
      );
    });
  });
}
