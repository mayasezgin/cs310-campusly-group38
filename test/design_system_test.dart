import 'package:campusly/models/event.dart';
import 'package:campusly/theme/app_colors.dart';
import 'package:campusly/theme/app_spacing.dart';
import 'package:campusly/theme/app_text_styles.dart';
import 'package:campusly/theme/app_theme.dart';
import 'package:campusly/theme/club_theme.dart';
import 'package:campusly/widgets/campusly_chip.dart';
import 'package:campusly/widgets/campusly_search_field.dart';
import 'package:campusly/widgets/campusly_wordmark.dart';
import 'package:campusly/widgets/editorial_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('palette', () {
    test('has the agreed brand and category colors', () {
      expect(AppColors.primary, const Color(0xFF153F34));
      expect(AppColors.accent, const Color(0xFFD8F48A));
      expect(AppColors.background, const Color(0xFFF4F5F1));
      expect(AppColors.transport, const Color(0xFFDFEAFC));
      expect(AppColors.dining, const Color(0xFFDCEEE0));
      expect(AppColors.academic, const Color(0xFFEAE3FB));
      expect(AppColors.social, const Color(0xFFFCE4D4));
      expect(AppColors.notices, const Color(0xFFFBEFC7));
      expect(AppColors.brandOrange, const Color(0xFFED754E));
    });

    test('text on every tone is readable (WCAG AA, 4.5:1)', () {
      const tones = [
        AppColors.transportTone,
        AppColors.diningTone,
        AppColors.academicTone,
        AppColors.socialTone,
        AppColors.noticesTone,
        AppColors.accentTone,
        AppColors.neutralTone,
      ];
      for (final tone in tones) {
        expect(
          _contrast(tone.foreground, tone.background),
          greaterThanOrEqualTo(4.5),
          reason: '$tone',
        );
        // Selected chips put white text on the tone's foreground.
        expect(
          _contrast(Colors.white, tone.foreground),
          greaterThanOrEqualTo(4.5),
          reason: 'white on ${tone.foreground}',
        );
      }
      expect(
        _contrast(AppColors.muted, AppColors.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppColors.muted, AppColors.surface),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('student and club screens share one event category mapping', () {
      for (final category in EventCategory.values) {
        expect(
          ClubPalette.category(category),
          AppColors.eventCategory(category),
        );
      }
    });
  });

  test('spacing follows the 4–32 dp scale with 20 dp page padding', () {
    expect(
      [
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
      ],
      [4, 8, 12, 16, 24, 32],
    );
    expect(AppSpacing.page, 20);
    expect(AppSpacing.pageGutter(400), 20);
    expect(AppSpacing.pageGutter(1300), 100);
  });

  group('theme', () {
    test('uses the palette and the system sans-serif', () {
      final theme = AppTheme.light(platform: TargetPlatform.iOS);
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.scaffoldBackgroundColor, AppColors.background);

      // No bundled font: iOS gets Apple's system font.
      expect(theme.textTheme.bodyMedium?.fontFamily, 'CupertinoSystemText');
      expect(
        theme.textTheme.headlineMedium?.fontFamily,
        'CupertinoSystemDisplay',
      );
    });

    test('headings are bold and tightly spaced', () {
      final textTheme = AppTheme.light().textTheme;
      for (final style in [
        textTheme.displaySmall,
        textTheme.headlineLarge,
        textTheme.headlineMedium,
        textTheme.headlineSmall,
        textTheme.titleLarge,
      ]) {
        expect(style?.fontWeight?.value, greaterThanOrEqualTo(700));
        expect(style?.letterSpacing, lessThan(0));
      }
    });

    test('component text styles have a font size', () {
      // ThemeData only adds sizes to its text theme when Theme.of reads it,
      // so a style copied from it while building would render at 14.
      final theme = AppTheme.light();
      double? size(WidgetStateProperty<TextStyle?>? style) =>
          style?.resolve({})?.fontSize;

      expect(theme.appBarTheme.titleTextStyle?.fontSize, 22);
      expect(theme.dialogTheme.titleTextStyle?.fontSize, 22);
      expect(
        theme.navigationBarTheme.labelTextStyle?.resolve({})?.fontSize,
        12,
      );
      expect(theme.chipTheme.labelStyle?.fontSize, 14);
      expect(theme.snackBarTheme.contentTextStyle?.fontSize, 14);
      expect(size(theme.filledButtonTheme.style?.textStyle), 14);
      expect(size(theme.outlinedButtonTheme.style?.textStyle), 14);
      expect(size(theme.textButtonTheme.style?.textStyle), 14);
    });

    testWidgets('app bar titles render at the title size', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(appBar: AppBar(title: const Text('Title'))),
        ),
      );

      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Title'),
      );
      expect(paragraph.text.style?.fontSize, 22);
    });

    test('the club theme builds on the same palette', () {
      final theme = ClubTheme.of(ThemeData());
      expect(theme.colorScheme.primary, AppColors.primary);
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
    });
  });

  group('CampuslyWordmark', () {
    testWidgets('is lowercase with an orange period', (tester) async {
      await tester.pumpWidget(_app(const CampuslyWordmark()));

      final text = tester.widget<Text>(find.text('campusly.'));
      expect(text.style?.color, AppColors.primary);
      final period = (text.textSpan! as TextSpan).children!.single as TextSpan;
      expect(period.text, '.');
      expect(period.style?.color, AppColors.brandOrange);
    });

    testWidgets('reads as "Campusly"', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(const CampuslyWordmark()));

      expect(find.bySemanticsLabel('Campusly'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('fits a narrow space at a very large text size', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _app(const SizedBox(width: 120, child: CampuslyWordmark(size: 30))),
      );

      final context = tester.element(find.byType(CampuslyWordmark));
      expect(MediaQuery.textScalerOf(context).scale(10), 30);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(CampuslyWordmark)).width, 120);
    });
  });

  testWidgets('EditorialHeading sets the accent in italic serif', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const EditorialHeading(
          'Make today a ',
          accent: 'good',
          trailing: ' campus day.',
        ),
      ),
    );

    final text = tester.widget<Text>(
      find.text('Make today a good campus day.'),
    );
    final accent = (text.textSpan! as TextSpan).children!.first as TextSpan;
    expect(accent.text, 'good');
    expect(accent.style?.fontStyle, FontStyle.italic);
    expect(accent.style?.fontFamily, AppTypography.serifFamily);
  });

  testWidgets('CampuslySearchField clears its text', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      _app(
        CampuslySearchField(hintText: 'Search events', onChanged: changes.add),
      ),
    );

    expect(find.text('Search events'), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.enterText(find.byType(TextField), 'quiz');
    await tester.pump();
    expect(find.byTooltip('Clear search'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('quiz'), findsNothing);
    expect(find.byTooltip('Clear search'), findsNothing);
    expect(changes, ['quiz', '']);
  });

  testWidgets('CampuslyChip reports taps and shows white text when selected', (
    tester,
  ) async {
    var selected = false;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => CampuslyChip(
            label: 'Sports',
            tone: AppColors.eventCategory(EventCategory.sports),
            selected: selected,
            onSelected: (value) => setState(() => selected = value),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sports'));
    await tester.pump();
    expect(selected, isTrue);

    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip));
    expect(chip.labelStyle?.color, Colors.white);
    expect(chip.selectedColor, AppColors.onAccentSoft);
  });
}
