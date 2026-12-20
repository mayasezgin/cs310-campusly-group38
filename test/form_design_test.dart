import 'dart:typed_data';

import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/event.dart';
import 'package:campusly/screens/club/add_event_screen.dart';
import 'package:campusly/screens/community/collaboration_form_screen.dart';
import 'package:campusly/screens/community/showcase_form_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/state/event_provider.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/theme/club_theme.dart';
import 'package:campusly/widgets/bottom_action_bar.dart';
import 'package:campusly/widgets/form/form_section.dart';
import 'package:campusly/widgets/form/image_link_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_event_repository.dart';
import 'fakes/fake_showcase_repository.dart';

const _club = ClubAccount(
  uid: 'uid-chess',
  email: 'chess@university.edu',
  clubName: 'Chess Club',
  emailVerified: true,
);

const _image = 'https://images.example.com/cover.png';

/// A 4 by 4 dark green PNG, so a preview can load without the network.
final _png = Uint8List.fromList([
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 4, //
  0, 0, 0, 4, 8, 6, 0, 0, 0, 169, 241, 158, 126, 0, 0, 0, 18, 73, 68, 65, //
  84, 120, 156, 99, 16, 181, 55, 249, 143, 140, 25, 72, 23, 0, 0, 41, 185, //
  24, 113, 130, 120, 223, 114, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

Event _event({String? imageUrl}) => Event(
  id: 'chess-1',
  title: 'Chess Tournament',
  description: 'Weekly rapid chess games for all levels.',
  startAt: DateTime(2030, 3, 10, 16),
  endAt: DateTime(2030, 3, 10, 18),
  location: 'FENS G032',
  category: EventCategory.clubs,
  organizerName: 'Chess Club',
  ownerId: _club.uid,
  imageUrl: imageUrl,
);

/// Sets the screen to [size] at [textScale], with [keyboard] dp of
/// keyboard, until the test ends.
void _useScreen(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  double keyboard = 0,
}) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Pumps [form] with the providers the forms use, backed by fakes.
Future<void> _pumpForm(
  WidgetTester tester,
  Widget form, {
  FakeEventRepository? events,
  FakeShowcaseRepository? showcases,
  FakeCollaborationRepository? collaborations,
  ClubAccount account = studentAda,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      key: UniqueKey(),
      providers: [
        ChangeNotifierProvider(
          create: (_) => ClubAuthProvider(FakeAuthService(signedIn: account)),
        ),
        ChangeNotifierProvider(
          create: (_) => EventProvider(events ?? FakeEventRepository()),
        ),
        ...communityProviders(
          showcases: showcases ?? FakeShowcaseRepository([]),
          collaborations:
              collaborations ?? FakeCollaborationRepository(collaborations: []),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: form),
    ),
  );
  await tester.pumpAndSettle();
}

/// Each form, as a student or club opens it.
final _forms = <(String, Widget, ClubAccount, String, List<String>)>[
  (
    'Create Event',
    ClubTheme(child: AddEventScreen(now: () => DateTime(2026, 11, 12, 9))),
    _club,
    'Publish Event',
    ['Event details', 'Date and place', 'Poster'],
  ),
  (
    'Edit Event',
    ClubTheme(
      child: AddEventScreen(
        event: _event(imageUrl: _image),
        now: () => DateTime(2026, 11, 12, 9),
      ),
    ),
    _club,
    'Save Changes',
    ['Event details', 'Date and place', 'Poster'],
  ),
  (
    'Share a Project',
    const ShowcaseFormScreen(),
    studentAda,
    'Share Project',
    ['Project', 'Link and image'],
  ),
  (
    'Edit Project',
    ShowcaseFormScreen(showcase: showcase('p1').copyWith(imageUrl: _image)),
    studentAda,
    'Save Changes',
    ['Project', 'Link and image'],
  ),
  (
    'Find Teammates',
    const CollaborationFormScreen(),
    studentAda,
    'Post Collaboration',
    ['Idea', 'Team'],
  ),
  (
    'Edit Collaboration',
    CollaborationFormScreen(collaboration: collaboration('c1')),
    studentAda,
    'Save Changes',
    ['Idea', 'Team'],
  ),
];

/// The field labelled [label].
Finder _field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

void main() {
  group('form layout', () {
    for (final (name, form, account, submit, sections) in _forms) {
      testWidgets('$name groups its fields under headings', (tester) async {
        _useScreen(tester);
        await _pumpForm(tester, form, account: account);

        expect([
          for (final section in tester.widgetList<FormSection>(
            find.byType(FormSection, skipOffstage: false),
          ))
            section.title,
        ], sections);
        for (final title in sections) {
          expect(
            tester.getSemantics(find.bySemanticsLabel(title)),
            isSemantics(label: title, isHeader: true),
            reason: title,
          );
        }
        expect(find.textContaining('All fields are required'), findsOneWidget);
        // Only the event and project forms have an image.
        expect(
          find.byType(ImageLinkField, skipOffstage: false),
          name.contains('Collaboration') || name == 'Find Teammates'
              ? findsNothing
              : findsOneWidget,
        );
      });

      testWidgets('$name keeps its action in the bottom bar, above the '
          'keyboard', (tester) async {
        _useScreen(tester);
        await _pumpForm(tester, form, account: account);

        final button = find.ancestor(
          of: find.text(submit),
          matching: find.byType(BottomActionBar),
        );
        expect(button, findsOneWidget);
        expect(tester.getRect(button).bottom, 844);

        // Focus the last text field, then bring up a keyboard.
        final lastField = find.byType(EditableText).last;
        await tester.ensureVisible(lastField);
        await tester.pumpAndSettle();
        await tester.tap(lastField);
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 3);
        await tester.pumpAndSettle();

        final bar = tester.getRect(button);
        expect(bar.bottom, 844 - 300);
        expect(tester.getSize(find.text(submit)).height, greaterThan(0));
        // The focused field scrolled into the space left above the bar.
        final focused = tester.getRect(lastField);
        expect(focused.bottom, lessThanOrEqualTo(bar.top));
        expect(focused.top, greaterThanOrEqualTo(0));
        expect(tester.takeException(), isNull);
      });

      testWidgets('$name fits a small phone with large text', (tester) async {
        _useScreen(tester, size: const Size(320, 568), textScale: 2);
        await _pumpForm(tester, form, account: account);

        expect(tester.takeException(), isNull);
        final button = tester.getRect(
          find.ancestor(
            of: find.text(submit),
            matching: find.byType(FilledButton),
          ),
        );
        expect(button.height, greaterThanOrEqualTo(48));
        expect(button.bottom, lessThanOrEqualTo(568));
        expect(button.width, greaterThan(250));
      });
    }

    testWidgets('event times sit side by side, and stack with large text', (
      tester,
    ) async {
      final form = ClubTheme(child: AddEventScreen(event: _event()));
      _useScreen(tester);
      await _pumpForm(tester, form, account: _club);
      expect(
        tester.getRect(find.text('End Time')).top,
        tester.getRect(find.text('Start Time')).top,
      );

      _useScreen(tester, size: const Size(320, 568), textScale: 2);
      await _pumpForm(tester, form, account: _club);
      expect(
        tester.getRect(find.text('End Time', skipOffstage: false)).top,
        greaterThan(
          tester.getRect(find.text('Start Time', skipOffstage: false)).bottom,
        ),
      );
    });
  });

  group('image link field', () {
    late TextEditingController controller;

    Future<void> pumpField(WidgetTester tester, {String text = ''}) async {
      controller = TextEditingController(text: text);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                child: ImageLinkField(
                  controller: controller,
                  label: 'Image URL (optional)',
                  validator: Event.imageUrlProblem,
                  fallback: const ColoredBox(color: Colors.teal),
                  previewLabel: 'Image preview',
                  emptyMessage: 'No image yet.',
                  loadedMessage: 'Looks good.',
                  brokenMessage: 'Check the link.',
                ),
              ),
            ),
          ),
        ),
      );
    }

    Finder preview() => find.byType(ImageLinkPreview);

    testWidgets('an empty field explains what students see', (tester) async {
      await pumpField(tester);
      expect(find.text('No image yet.'), findsOneWidget);
      expect(preview(), findsNothing);
      expect(find.byTooltip('Clear image URL'), findsNothing);
    });

    testWidgets('invalid links never load a preview', (tester) async {
      await pumpField(tester);
      for (final bad in [
        'not a link',
        'http://images.example.com/a.png',
        'https://images.example.com/my poster.png',
      ]) {
        await tester.enterText(find.byType(TextFormField), bad);
        await tester.pump(ImageLinkField.previewDelay * 2);
        expect(preview(), findsNothing, reason: bad);
        expect(find.text('No image yet.'), findsNothing, reason: bad);
      }
    });

    testWidgets('a valid link loads once typing pauses', (tester) async {
      await pumpField(tester);
      await tester.enterText(find.byType(TextFormField), _image);
      await tester.pump();
      expect(preview(), findsNothing);
      await tester.pump(
        ImageLinkField.previewDelay - const Duration(milliseconds: 1),
      );
      expect(preview(), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(preview(), findsOneWidget);
      expect(find.text('Loading preview...'), findsOneWidget);

      // Network images fail in widget tests, like a broken link.
      await tester.pumpAndSettle();
      expect(find.text('Image did not load'), findsOneWidget);
      expect(find.text('Check the link.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an existing image shows at once', (tester) async {
      await pumpField(tester, text: _image);
      expect(preview(), findsOneWidget);
      expect(find.byTooltip('Clear image URL'), findsOneWidget);
    });

    testWidgets('Replace selects the old link, ready to type over', (
      tester,
    ) async {
      await pumpField(tester, text: _image);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace image'));
      await tester.pump();

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: _image.length),
      );
      expect(preview(), findsOneWidget);
    });

    testWidgets('Remove clears the link and the preview', (tester) async {
      await pumpField(tester, text: _image);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove image'));
      await tester.pump();

      expect(controller.text, isEmpty);
      expect(preview(), findsNothing);
      expect(find.text('No image yet.'), findsOneWidget);
    });
  });

  group('image preview', () {
    var replaced = 0;
    var removed = 0;

    Future<void> pumpPreview(
      WidgetTester tester,
      ImageProvider image, {
      double width = 350,
      double textScale = 1,
    }) async {
      replaced = 0;
      removed = 0;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: ImageLinkPreview(
                  image: image,
                  semanticLabel: 'Poster preview',
                  fallback: const ColoredBox(color: Colors.teal),
                  loadedMessage: 'Students see this poster.',
                  brokenMessage: 'Check the link.',
                  onReplace: () => replaced++,
                  onRemove: () => removed++,
                ),
              ),
            ),
          ),
        ),
      );
    }

    /// Lets the image decode, which needs real time.
    Future<void> decode(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
    }

    testWidgets('shows the image and where students see it', (tester) async {
      await pumpPreview(tester, MemoryImage(_png));
      expect(find.text('Loading preview...'), findsOneWidget);
      await decode(tester);

      expect(find.text('Image loaded'), findsOneWidget);
      expect(find.text('Students see this poster.'), findsOneWidget);
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Poster preview')),
        isSemantics(label: 'Poster preview', isImage: true),
      );
    });

    testWidgets('a broken image says so and keeps both actions', (
      tester,
    ) async {
      await pumpPreview(tester, MemoryImage(Uint8List.fromList([1, 2, 3, 4])));
      await decode(tester);

      expect(find.text('Image did not load'), findsOneWidget);
      expect(find.text('Check the link.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Replace image'));
      await tester.tap(find.text('Remove image'));
      expect((replaced, removed), (1, 1));
    });

    testWidgets('actions are 48 dp tall and stack with large text', (
      tester,
    ) async {
      // Wide enough for both buttons in the wide test font.
      await pumpPreview(tester, MemoryImage(_png), width: 700);
      await decode(tester);
      for (final label in ['Replace image', 'Remove image']) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byType(TextButton),
        );
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
      final replace = tester.getRect(find.text('Replace image'));
      final remove = tester.getRect(find.text('Remove image'));
      expect(remove.top, replace.top);

      await pumpPreview(tester, MemoryImage(_png), width: 280, textScale: 2);
      await decode(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Remove image')).top,
        greaterThanOrEqualTo(tester.getRect(find.text('Replace image')).bottom),
      );
    });
  });

  group('editing keeps images', () {
    testWidgets('a project keeps its image unless it is removed', (
      tester,
    ) async {
      _useScreen(tester);
      final project = showcase('p1').copyWith(imageUrl: _image);
      final showcases = FakeShowcaseRepository([project]);
      Future<void> open() =>
          _pumpForm(
            tester,
            Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () =>
                      ShowcaseFormScreen.open(context, showcase: project),
                  child: const Text('Open'),
                ),
              ),
            ),
            showcases: showcases,
          ).then((_) async {
            await tester.tap(find.text('Open'));
            await tester.pumpAndSettle();
          });

      await open();
      expect(find.byType(ImageLinkPreview), findsOneWidget);
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect((await showcases.getShowcase('p1'))!.imageUrl, _image);

      await open();
      await tester.ensureVisible(find.text('Remove image'));
      await tester.tap(find.text('Remove image'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();
      expect((await showcases.getShowcase('p1'))!.imageUrl, isNull);
    });

    testWidgets('a new project link replaces the image on save', (
      tester,
    ) async {
      _useScreen(tester);
      final project = showcase('p1').copyWith(imageUrl: _image);
      final showcases = FakeShowcaseRepository([project]);
      await _pumpForm(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  ShowcaseFormScreen.open(context, showcase: project),
              child: const Text('Open'),
            ),
          ),
        ),
        showcases: showcases,
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      const replacement = 'https://cdn.example.org/new-cover.jpg';
      await tester.ensureVisible(_field('Project Image URL (optional)'));
      await tester.enterText(
        _field('Project Image URL (optional)'),
        replacement,
      );
      await tester.pump(ImageLinkField.previewDelay);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect((await showcases.getShowcase('p1'))!.imageUrl, replacement);
    });
  });
}
