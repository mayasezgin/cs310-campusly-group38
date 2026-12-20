import 'package:campusly/models/club_account.dart';
import 'package:campusly/models/showcase.dart';
import 'package:campusly/screens/community/showcase_form_screen.dart';
import 'package:campusly/screens/showcase_details_screen.dart';
import 'package:campusly/screens/showcase_screen.dart';
import 'package:campusly/state/club_auth_provider.dart';
import 'package:campusly/state/community_providers.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/widgets/campusly_card.dart';
import 'package:campusly/widgets/community_tags.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fakes/community_fixtures.dart';
import 'fakes/fake_auth_service.dart';
import 'fakes/fake_collaboration_repository.dart';
import 'fakes/fake_showcase_repository.dart';

/// The showcase list, signed in as [account] (Ada by default).
Widget showcaseTestApp(
  List<Showcase> projects, {
  ClubAccount account = studentAda,
  FakeShowcaseRepository? repository,
  double textScale = 1,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ClubAuthProvider>(
        create: (_) => ClubAuthProvider(FakeAuthService(signedIn: account)),
      ),
      ...communityProviders(
        showcases: repository ?? FakeShowcaseRepository(projects),
        collaborations: FakeCollaborationRepository(collaborations: []),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const Scaffold(body: ShowcaseScreen()),
    ),
  );
}

/// Sets the screen to [size] logical pixels until the test ends.
void useScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<void> openProject(WidgetTester tester, String title) async {
  final card = find.text(title);
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

/// The images drawn for projects, under [of] when given.
Finder projectImages({Finder? of}) => find.descendant(
  of: of ?? find.byType(ProjectImage),
  matching: find.byType(Image),
);

/// The address an [Image] loads.
String? imageUrl(Image image) {
  var provider = image.image;
  if (provider is ResizeImage) provider = provider.imageProvider;
  return provider is NetworkImage ? provider.url : null;
}

final verticalList = find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

void main() {
  final firstProject = showcase('s1').copyWith(
    title: 'Campus Solar Tracker',
    description: 'An application monitoring solar energy.',
    tags: ['Flutter'],
  );

  final secondProject = showcase('s2').copyWith(
    title: 'Visual Story Archive',
    description: 'A collection of student design work.',
    tags: ['Design'],
  );

  const solarImage = 'https://images.example.com/solar.png';

  group('Showcase list', () {
    testWidgets('Shows an empty state with no projects', (tester) async {
      await tester.pumpWidget(showcaseTestApp([]));
      await tester.pumpAndSettle();

      expect(find.text('No student projects yet'), findsOneWidget);
      // The Community tab has the only page title.
      expect(find.text('Student Showcase'), findsNothing);
      expect(find.text('CREATED BY STUDENTS'), findsNothing);
    });

    testWidgets('Displays projects from ShowcaseProvider', (tester) async {
      await tester.pumpWidget(showcaseTestApp([firstProject, secondProject]));
      await tester.pumpAndSettle();

      expect(find.text('Campus Solar Tracker'), findsOneWidget);
      expect(find.text('Visual Story Archive'), findsOneWidget);
      expect(find.text('2 projects'), findsOneWidget);
    });

    testWidgets('Search filters projects by tags', (tester) async {
      await tester.pumpWidget(showcaseTestApp([firstProject, secondProject]));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Flutter');
      await tester.pumpAndSettle();

      expect(find.text('Campus Solar Tracker'), findsOneWidget);
      expect(find.text('Visual Story Archive'), findsNothing);
      expect(find.text('1 project'), findsOneWidget);
    });

    testWidgets('Search without matches says so', (tester) async {
      await tester.pumpWidget(showcaseTestApp([firstProject]));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Quantum');
      await tester.pumpAndSettle();

      expect(find.text('No matching projects'), findsOneWidget);
    });

    testWidgets('Tag chips filter projects', (tester) async {
      await tester.pumpWidget(showcaseTestApp([firstProject, secondProject]));
      await tester.pumpAndSettle();

      final designChip = find.widgetWithText(ChoiceChip, 'Design');

      await tester.ensureVisible(designChip);
      await tester.pumpAndSettle();
      await tester.tap(designChip);
      await tester.pumpAndSettle();

      expect(find.text('Visual Story Archive'), findsOneWidget);
      expect(find.text('Campus Solar Tracker'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pumpAndSettle();
      expect(find.text('Campus Solar Tracker'), findsOneWidget);
    });

    testWidgets('Many skill filters stay on one line that scrolls sideways', (
      tester,
    ) async {
      useScreen(tester, const Size(390, 844));
      final skills = [for (var i = 0; i < 12; i++) 'Skill number $i'];
      await tester.pumpWidget(
        showcaseTestApp([
          for (var i = 0; i < 12; i++)
            showcase('p$i', daysAgo: i, tags: [skills[i]]),
        ]),
      );
      await tester.pumpAndSettle();

      final all = tester.getRect(find.widgetWithText(ChoiceChip, 'All'));
      final last = find.widgetWithText(ChoiceChip, 'Skill number 9');
      // On the same line as All, past the right edge.
      expect(tester.getRect(last).top, all.top);
      expect(tester.getRect(last).left, greaterThan(390));

      final row = find.ancestor(
        of: last,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.right,
        ),
      );
      await tester.scrollUntilVisible(last, 200, scrollable: row);
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(find.text('1 project'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Cards show the title, a short description, skills and the '
        'creator', (tester) async {
      final description = 'A long description of the solar tracker. ' * 10;
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(
            description: description,
            tags: ['Flutter', 'Firebase', 'Maps', 'Charts', 'IoT'],
            authorName: 'Ada Yilmaz',
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Campus Solar Tracker'), findsOneWidget);
      expect(find.text('Ada Yilmaz'), findsOneWidget);
      final preview = tester.widget<Text>(find.text(description));
      expect(preview.maxLines, 2);
      expect(preview.overflow, TextOverflow.ellipsis);
      // Two skills, then a count of the rest.
      Finder onCard(String text) => find.descendant(
        of: find.byType(SkillChips),
        matching: find.text(text),
      );
      expect(onCard('Flutter'), findsOneWidget);
      expect(onCard('Firebase'), findsOneWidget);
      expect(onCard('Maps'), findsNothing);
      expect(onCard('+3'), findsOneWidget);
      expect(find.text('STUDENT PROJECT'), findsNothing);
    });

    testWidgets('Cards show the project image from its link', (tester) async {
      await tester.pumpWidget(
        showcaseTestApp([firstProject.copyWith(imageUrl: solarImage)]),
      );
      await tester.pumpAndSettle();

      final image = tester.widget<Image>(projectImages());
      expect(imageUrl(image), solarImage);
      // The title is under it, so the image isn't read out.
      expect(image.excludeFromSemantics, isTrue);

      // The image spans the top of the card at 16:10, above the title.
      final imageRect = tester.getRect(find.byType(ProjectImage));
      final card = tester.getRect(find.byType(CampuslyCard));
      expect(imageRect.width / imageRect.height, closeTo(1.6, 0.01));
      expect(imageRect.left, card.left);
      expect(imageRect.right, card.right);
      expect(imageRect.top, card.top);
      expect(
        tester.getRect(find.text('Campus Solar Tracker')).top,
        greaterThan(imageRect.bottom),
      );
    });

    testWidgets('Projects without an image show a light bulb tile of the '
        'same size', (tester) async {
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(imageUrl: solarImage),
          secondProject,
        ]),
      );
      await tester.pumpAndSettle();

      expect(projectImages(), findsOneWidget);
      // The second card's tile, and the first card's under its loading
      // image, are as large as the image.
      final withImage = tester.getSize(find.byType(ProjectImage).first);
      final tiles = find.byType(ProjectImageFallback);
      expect(tiles, findsNWidgets(2));
      expect(tester.getSize(tiles.at(0)), withImage);
      expect(tester.getSize(tiles.at(1)), withImage);
    });

    testWidgets('A broken image falls back to the light bulb tile', (
      tester,
    ) async {
      await tester.pumpWidget(
        showcaseTestApp([firstProject.copyWith(imageUrl: solarImage)]),
      );
      // Widget tests cannot load network images, like a broken link.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProjectImageFallback), findsOneWidget);
      // Only the fallback is drawn: no image fading in over it.
      expect(
        find.descendant(
          of: find.byType(ProjectImage),
          matching: find.byType(RawImage),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('A long list is built as it scrolls', (tester) async {
      await tester.pumpWidget(
        showcaseTestApp([
          for (var i = 0; i < 60; i++) showcase('p$i', daysAgo: i),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Showcase p0'), findsOneWidget);
      expect(find.text('Showcase p59'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Showcase p59'),
        500,
        scrollable: verticalList.first,
      );
      expect(find.text('Showcase p59'), findsOneWidget);
    });

    testWidgets('A standard phone shows several cards', (tester) async {
      useScreen(tester, const Size(390, 700));
      await tester.pumpWidget(
        showcaseTestApp([
          for (var i = 0; i < 6; i++) showcase('p$i', daysAgo: i),
        ]),
      );
      await tester.pumpAndSettle();

      var visible = 0;
      for (var i = 0; i < 6; i++) {
        final title = find.text('Showcase p$i');
        if (title.evaluate().isNotEmpty &&
            tester.getRect(title).bottom <= 700) {
          visible++;
        }
      }
      expect(visible, greaterThanOrEqualTo(3));
    });

    /// The left edges of the titles of [count] projects, after laying the
    /// list out on [size] with [textScale].
    Future<List<Offset>> titlePositions(
      WidgetTester tester,
      Size size, {
      int count = 5,
      double textScale = 1,
    }) async {
      useScreen(tester, size);
      await tester.pumpWidget(
        showcaseTestApp([
          for (var i = 0; i < count; i++)
            showcase('p$i', daysAgo: i).copyWith(title: 'P$i'),
        ], textScale: textScale),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return [
        for (var i = 0; i < count; i++) tester.getTopLeft(find.text('P$i')),
      ];
    }

    /// How many titles share the first title's row.
    int firstRow(List<Offset> titles) =>
        titles.where((t) => t.dy == titles.first.dy).length;

    testWidgets('Phones show two cards per row', (tester) async {
      final titles = await titlePositions(tester, const Size(390, 844));
      expect(firstRow(titles), 2);
      expect(titles[2].dx, titles[0].dx);
      expect(titles[2].dy, greaterThan(titles[0].dy));
    });

    testWidgets('Tablets show three cards per row', (tester) async {
      final titles = await titlePositions(tester, const Size(768, 1024));
      expect(firstRow(titles), 3);
    });

    testWidgets('Large screens show four cards per row', (tester) async {
      final titles = await titlePositions(tester, const Size(1280, 800));
      expect(firstRow(titles), 4);
    });

    testWidgets('Narrow phones and large text use one column', (tester) async {
      // Cards further down are only built when scrolled to.
      final narrow = await titlePositions(
        tester,
        const Size(320, 568),
        count: 2,
      );
      expect(firstRow(narrow), 1);
      expect(narrow[1].dx, narrow[0].dx);

      final largeText = await titlePositions(
        tester,
        const Size(390, 844),
        count: 2,
        textScale: 1.5,
      );
      expect(firstRow(largeText), 1);
    });

    test('The column count follows the width and the text size', () {
      const normal = TextScaler.noScaling;
      expect(ShowcaseScreen.columnsFor(280, normal), 1);
      expect(ShowcaseScreen.columnsFor(350, normal), 2);
      expect(ShowcaseScreen.columnsFor(560, normal), 2);
      expect(ShowcaseScreen.columnsFor(728, normal), 3);
      expect(ShowcaseScreen.columnsFor(984, normal), 4);
      expect(ShowcaseScreen.columnsFor(1100, normal), 4);
      // Larger text needs wider cards.
      expect(ShowcaseScreen.columnsFor(350, const TextScaler.linear(1.5)), 1);
      expect(ShowcaseScreen.columnsFor(728, const TextScaler.linear(2)), 2);
      expect(ShowcaseScreen.columnsFor(1100, const TextScaler.linear(2)), 3);
    });

    testWidgets('Cards in a row are equally tall and their creators line up', (
      tester,
    ) async {
      useScreen(tester, const Size(390, 844));
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(
            description: 'Short.',
            tags: [],
            authorName: 'Ada Yilmaz',
          ),
          secondProject.copyWith(
            description: 'A much longer description. ' * 6,
            tags: ['Flutter', 'Firebase', 'Maps'],
            authorName: 'Berk Demir',
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final cards = find.byType(CampuslyCard);
      expect(
        tester.getSize(cards.first).height,
        tester.getSize(cards.last).height,
      );
      expect(
        tester.getRect(find.text('Ada Yilmaz')).bottom,
        tester.getRect(find.text('Berk Demir')).bottom,
      );
    });

    testWidgets('Long content fits every screen size without overflowing', (
      tester,
    ) async {
      final busy = firstProject.copyWith(
        title: 'An unusually long project title that wraps ' * 3,
        description: 'Details. ' * 100,
        tags: ['Machine learning', 'Embedded systems', 'UX research'],
        authorName: 'A student with a remarkably long name',
        projectUrl: 'https://github.com/example/solar',
      );
      for (final (size, textScale) in [
        (const Size(320, 568), 1.0),
        (const Size(375, 667), 1.0),
        (const Size(390, 844), 1.3),
        (const Size(430, 932), 1.0),
        (const Size(768, 1024), 1.0),
        (const Size(1024, 768), 1.5),
        (const Size(1440, 900), 2.0),
      ]) {
        useScreen(tester, size);
        await tester.pumpWidget(
          showcaseTestApp([
            busy,
            secondProject,
            busy.copyWith(id: 'busy-2', imageUrl: solarImage),
          ], textScale: textScale),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size × $textScale');
      }
    });

    testWidgets('Long content and large text on a small phone do not '
        'overflow', (tester) async {
      useScreen(tester, const Size(320, 568));
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(
            title: 'An unusually long project title that wraps ' * 3,
            description: 'Details. ' * 100,
            tags: ['Machine learning', 'Embedded systems', 'UX research'],
            authorName: 'A student with a remarkably long name',
            projectUrl: 'https://github.com/example/solar',
          ),
        ], textScale: 2),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final title = tester.widget<Text>(
        find.textContaining('An unusually long project title'),
      );
      expect(title.maxLines, 2);
    });
  });

  group('Skill chips on one line', () {
    /// [labels] in a box [width] wide, two at most.
    Future<void> pumpChips(
      WidgetTester tester,
      List<String> labels,
      double width,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: SkillChips(labels: labels, maxShown: 2, singleLine: true),
            ),
          ),
        ),
      );
    }

    /// The chips that are drawn, rather than kept aside.
    List<String> shown(WidgetTester tester) => [
      for (final label in [
        'Flutter',
        'UI',
        'Science Communication',
        '+1',
        '+2',
      ])
        if (find.text(label).hitTestable().evaluate().isNotEmpty) label,
    ];

    testWidgets('shows two skills and the count when they fit', (tester) async {
      await pumpChips(tester, ['Flutter', 'UI', 'Maps'], 600);
      expect(shown(tester), ['Flutter', 'UI', '+1']);
    });

    testWidgets('moves a skill that does not fit into the count', (
      tester,
    ) async {
      await pumpChips(tester, [
        'Flutter',
        'Science Communication',
        'Maps',
      ], 250);
      expect(shown(tester), ['Flutter', '+2']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shortens a first skill longer than the line', (tester) async {
      await pumpChips(tester, ['Science Communication', 'Maps'], 150);
      expect(shown(tester), ['Science Communication', '+1']);
      final chip = tester.getRect(find.text('Science Communication'));
      expect(chip.right, lessThanOrEqualTo(150));
      expect(tester.takeException(), isNull);
    });

    testWidgets('chips kept aside are not read out', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpChips(tester, ['Flutter', 'Science Communication', 'X'], 250);
      expect(find.bySemanticsLabel('Flutter'), findsOneWidget);
      expect(find.bySemanticsLabel('2 more'), findsOneWidget);
      expect(find.bySemanticsLabel('Science Communication'), findsNothing);
      expect(find.bySemanticsLabel('1 more'), findsNothing);
      semantics.dispose();
    });

    testWidgets('portfolio cards keep their skills on one line', (
      tester,
    ) async {
      useScreen(tester, const Size(390, 844));
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(
            tags: ['Biology', 'Science Communication', 'Physics'],
          ),
          secondProject,
        ]),
      );
      await tester.pumpAndSettle();

      final chips = find.descendant(
        of: find.byType(SkillChips).first,
        matching: find.byType(Text),
      );
      final tops = {
        for (final element in chips.hitTestable().evaluate())
          tester.getRect(find.byWidget(element.widget)).top,
      };
      expect(tops, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  });

  group('Showcase Details', () {
    testWidgets('Tapping a project opens its details', (tester) async {
      await tester.pumpWidget(showcaseTestApp([firstProject]));
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      expect(find.byType(ShowcaseDetailsScreen), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(
        find.text('An application monitoring solar energy.'),
        findsOneWidget,
      );
      expect(find.text('STUDENT SHOWCASE'), findsNothing);
    });

    testWidgets('Shows the creator, the full description and every skill '
        'once', (tester) async {
      final description = 'A long description of the solar tracker. ' * 10;
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(
            description: description,
            tags: ['Flutter', 'Firebase', 'Maps', 'Charts', 'IoT'],
            authorName: 'Ada Yilmaz',
          ),
        ]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      final details = find.byType(ShowcaseDetailsScreen);
      Finder inDetails(String text) =>
          find.descendant(of: details, matching: find.text(text));

      expect(inDetails('Campus Solar Tracker'), findsOneWidget);
      expect(inDetails('By Ada Yilmaz'), findsOneWidget);
      final full = tester.widget<SelectableText>(
        find.descendant(of: details, matching: find.byType(SelectableText)),
      );
      expect(full.data, description);
      expect(full.maxLines, isNull);
      for (final skill in ['Flutter', 'Firebase', 'Maps', 'Charts', 'IoT']) {
        expect(inDetails(skill), findsOneWidget);
      }
      expect(inDetails('+2'), findsNothing);
    });

    testWidgets('The project image leads the page', (tester) async {
      useScreen(tester, const Size(390, 844));
      await tester.pumpWidget(
        showcaseTestApp([firstProject.copyWith(imageUrl: solarImage)]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      final details = find.byType(ShowcaseDetailsScreen);
      final image = tester.widget<Image>(projectImages(of: details));
      expect(imageUrl(image), solarImage);
      expect(image.semanticLabel, 'Image of Campus Solar Tracker');

      final imageRect = tester.getRect(
        find.descendant(of: details, matching: find.byType(ProjectImage)),
      );
      final title = tester.getRect(
        find.descendant(
          of: details,
          matching: find.text('Campus Solar Tracker'),
        ),
      );
      expect(imageRect.bottom, lessThan(title.top));
      // 16:9 across the page.
      expect(imageRect.width, closeTo(390 - 40, 0.5));
      expect(imageRect.height, closeTo((390 - 40) * 9 / 16, 0.5));
    });

    testWidgets('Without an image the title comes first', (tester) async {
      await tester.pumpWidget(showcaseTestApp([firstProject]));
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      expect(
        find.descendant(
          of: find.byType(ShowcaseDetailsScreen),
          matching: find.byType(ProjectImage),
        ),
        findsNothing,
      );
    });

    testWidgets('A broken image falls back on the details page', (
      tester,
    ) async {
      await tester.pumpWidget(
        showcaseTestApp([firstProject.copyWith(imageUrl: solarImage)]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(ShowcaseDetailsScreen),
          matching: find.byType(ProjectImageFallback),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('The project link can be copied', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      const link = 'https://github.com/example/solar';
      await tester.pumpWidget(
        showcaseTestApp([firstProject.copyWith(projectUrl: link)]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      expect(find.text(link), findsOneWidget);
      final copy = find.text('Copy project link');
      await tester.ensureVisible(copy);
      await tester.pumpAndSettle();
      await tester.tap(copy);
      await tester.pumpAndSettle();

      expect(copied, link);
      expect(find.text('Project link copied to clipboard.'), findsOneWidget);
    });

    testWidgets('Only the creator can edit or delete', (tester) async {
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject,
          showcase(
            'berk',
            author: studentBerk,
            daysAgo: 1,
          ).copyWith(title: 'Berk Project'),
        ]),
      );
      await tester.pumpAndSettle();

      await openProject(tester, 'Berk Project');
      expect(find.byTooltip('Edit project'), findsNothing);
      expect(find.byTooltip('Delete project'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openProject(tester, 'Campus Solar Tracker');
      expect(find.byTooltip('Edit project'), findsOneWidget);
      expect(find.byTooltip('Delete project'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit project'));
      await tester.pumpAndSettle();
      expect(find.byType(ShowcaseFormScreen), findsOneWidget);
      expect(find.text('Edit Project'), findsOneWidget);
    });

    testWidgets('The creator can delete after confirming', (tester) async {
      final repository = FakeShowcaseRepository([firstProject, secondProject]);
      await tester.pumpWidget(showcaseTestApp([], repository: repository));
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      // Cancelling keeps it.
      await tester.tap(find.byTooltip('Delete project'));
      await tester.pumpAndSettle();
      expect(find.text('Delete project?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(ShowcaseDetailsScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Delete project'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.byType(ShowcaseDetailsScreen), findsNothing);
      expect(find.text('Project deleted.'), findsOneWidget);
      expect(find.text('Campus Solar Tracker'), findsNothing);
      expect(find.text('Visual Story Archive'), findsOneWidget);
    });

    testWidgets('A removed project says it is unavailable', (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ClubAuthProvider>(
              create: (_) =>
                  ClubAuthProvider(FakeAuthService(signedIn: studentAda)),
            ),
            ...communityProviders(
              showcases: FakeShowcaseRepository([firstProject]),
              collaborations: FakeCollaborationRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ShowcaseDetailsScreen(showcaseId: 'gone'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project unavailable'), findsOneWidget);
      expect(find.text('Back to Showcase'), findsOneWidget);
    });

    testWidgets('Tablets center the details at a readable width', (
      tester,
    ) async {
      useScreen(tester, const Size(1024, 768));
      await tester.pumpWidget(
        showcaseTestApp([firstProject.copyWith(imageUrl: solarImage)]),
      );
      await tester.pumpAndSettle();
      await openProject(tester, 'Campus Solar Tracker');

      final image = tester.getRect(
        find.descendant(
          of: find.byType(ShowcaseDetailsScreen),
          matching: find.byType(ProjectImage),
        ),
      );
      expect(image.width, 720);
      expect(image.left, closeTo((1024 - 720) / 2, 0.5));
      // Never taller than 320, so the text starts on screen.
      expect(image.height, 320);
    });

    testWidgets('Large text on a small phone does not overflow', (
      tester,
    ) async {
      useScreen(tester, const Size(320, 568));
      final title = 'An unusually long project title that wraps ' * 3;
      await tester.pumpWidget(
        showcaseTestApp([
          firstProject.copyWith(
            title: title,
            imageUrl: solarImage,
            projectUrl: 'https://github.com/example/a-very-long-repository',
            tags: ['Machine learning', 'Embedded systems', 'UX research'],
          ),
        ], textScale: 2),
      );
      await tester.pumpAndSettle();
      await openProject(tester, title);

      expect(find.byType(ShowcaseDetailsScreen), findsOneWidget);
      final copy = find.text('Copy project link');
      await tester.scrollUntilVisible(
        copy,
        300,
        scrollable: find
            .descendant(
              of: find.byType(ShowcaseDetailsScreen),
              matching: verticalList,
            )
            .first,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
