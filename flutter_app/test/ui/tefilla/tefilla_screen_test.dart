import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/liturgy/visible_tefilla.dart';
import 'package:davening/data/preferences/preference_enums.dart';
import 'package:davening/data/preferences/preferences_repository.dart';
import 'package:davening/data/providers.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:davening/ui/tefilla/section_drawer.dart';
import 'package:davening/ui/tefilla/tefilla_screen.dart';
import 'package:davening/ui/theme/app_theme.dart';
import 'package:davening/ui/theme/hebrew_typeface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

LiturgyRuling ruling({Set<TefillaCondition> notSaid = const {}, Set<TefillaCondition> recentlySwitched = const {}, int? omerCount}) =>
    LiturgyRuling(
      saidToday: {for (final condition in TefillaCondition.values) condition: !notSaid.contains(condition)},
      recentlySwitched: recentlySwitched,
      omerCount: omerCount,
      omerCountHebrew: omerCount == null ? null : 'היום $omerCount לעומר',
    );

const Tefilla fixture = Tefilla(
  type: TefillaType.shacharit,
  nusach: Nusach.ashkenaz,
  source: 'Test source',
  translationSource: 'Test translation',
  sections: [
    TefillaSection(
      title: 'מודה אני',
      paragraphs: [
        TefillaParagraph(he: '<b>מודה</b> אני לפניך', en: 'I give thanks'),
        TefillaParagraph(he: 'הוראה לפני', en: 'Instruction before', instruction: true),
        TefillaParagraph(he: 'ברוך אתה <small>בלחש</small> לעולם', en: 'Blessed <small>quietly</small> forever'),
      ],
    ),
    TefillaSection(
      title: 'תחנון',
      condition: TefillaCondition.tachanun,
      paragraphs: [TefillaParagraph(he: 'ויאמר דוד', en: 'And David said')],
    ),
    TefillaSection(
      title: 'גבורות',
      paragraphs: [
        TefillaParagraph(he: 'משיב הרוח', en: 'Who makes the wind blow', condition: TefillaCondition.mashivHaruach),
        TefillaParagraph(he: 'מוריד הטל', en: 'Who brings dew', condition: TefillaCondition.moridHatal),
      ],
    ),
    TefillaSection(
      title: 'ספירת העומר',
      condition: TefillaCondition.omer,
      paragraphs: [TefillaParagraph(he: 'הנני מוכן', en: 'I am ready')],
    ),
  ],
);

class Harness {
  Harness(this.repository, this.container);

  final PreferencesRepository repository;
  final ProviderContainer container;
}

Future<Harness> pumpScreen(
  WidgetTester tester, {
  Tefilla tefilla = fixture,
  LiturgyRuling? liturgy,
  Map<String, Object> preferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final repository = PreferencesRepository(await SharedPreferences.getInstance());
  final visible = buildVisibleTefilla(tefilla, liturgy);
  final container = ProviderContainer(
    overrides: [
      preferencesRepositoryProvider.overrideWithValue(repository),
      visibleTefillaProvider(tefilla.type).overrideWith((ref) async => visible),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light, home: TefillaScreen(type: tefilla.type)),
    ),
  );
  await tester.pumpAndSettle();
  return Harness(repository, container);
}

Text richTextContaining(WidgetTester tester, String text) => tester.widget<Text>(
      find.byWidgetPredicate((widget) => widget is Text && (widget.textSpan?.toPlainText().contains(text) ?? false)).first,
    );

void main() {
  testWidgets('renders title, sections, paragraphs and the source footer', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Shacharit'), findsOneWidget);
    expect(find.text('מודה אני'), findsOneWidget);
    expect(find.text('מודה אני לפניך'), findsOneWidget);
    expect(find.text('I give thanks'), findsOneWidget);
    expect(find.text('Test source · Test translation'), findsOneWidget);
  });

  testWidgets('instructions are hidden by default', (tester) async {
    await pumpScreen(tester);
    expect(find.text('הוראה לפני'), findsNothing);
    expect(find.text('Instruction before'), findsNothing);
    expect(find.textContaining('בלחש'), findsNothing);
    expect(find.text('ברוך אתה לעולם'), findsOneWidget);
    expect(find.text('Blessed forever'), findsOneWidget);
  });

  testWidgets('long-press reveals and hides one paragraph\'s instructions', (tester) async {
    await pumpScreen(tester);
    await tester.longPress(find.text('ברוך אתה לעולם'));
    await tester.pumpAndSettle();
    expect(find.text('Show instructions'), findsOneWidget);
    await tester.tap(find.text('Show instructions'));
    await tester.pumpAndSettle();
    expect(find.text('הוראה לפני'), findsOneWidget);
    expect(find.text('Instruction before'), findsOneWidget);
    expect(find.text('ברוך אתה בלחש לעולם'), findsOneWidget);
    expect(find.text('Blessed quietly forever'), findsOneWidget);

    final inline = richTextContaining(tester, 'ברוך אתה בלחש');
    final quiet = (inline.textSpan! as TextSpan).children!.cast<TextSpan>().firstWhere((span) => span.text == 'בלחש');
    final base = (inline.textSpan! as TextSpan).style!.fontSize!;
    expect(quiet.style!.fontSize, closeTo(base * 0.8, 0.001));

    await tester.longPress(find.text('ברוך אתה בלחש לעולם'));
    await tester.pumpAndSettle();
    expect(find.text('Hide instructions'), findsOneWidget);
    await tester.tap(find.text('Hide instructions'));
    await tester.pumpAndSettle();
    expect(find.text('הוראה לפני'), findsNothing);
    expect(find.text('ברוך אתה לעולם'), findsOneWidget);
  });

  testWidgets('paragraphs without instructions offer no menu', (tester) async {
    await pumpScreen(tester);
    await tester.longPress(find.text('מודה אני לפניך'));
    await tester.pumpAndSettle();
    expect(find.text('Show instructions'), findsNothing);
    expect(find.byType(MenuItemButton), findsNothing);
  });

  testWidgets('with Show instructions on everything is shown and long-press has no menu', (tester) async {
    await pumpScreen(tester, preferences: {PreferenceKeys.showInstructions: true});
    expect(find.text('הוראה לפני'), findsOneWidget);
    expect(find.text('ברוך אתה בלחש לעולם'), findsOneWidget);
    await tester.longPress(find.text('ברוך אתה בלחש לעולם'));
    await tester.pumpAndSettle();
    expect(find.text('Hide instructions'), findsNothing);
    expect(find.text('Show instructions'), findsNothing);
  });

  testWidgets('orphan instructions follow only the global toggle', (tester) async {
    const orphan = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(title: 'הקדמה', paragraphs: [TefillaParagraph(he: 'רק הוראה', instruction: true)]),
        TefillaSection(title: 'גוף', paragraphs: [TefillaParagraph(he: 'תפילה')]),
      ],
    );
    await pumpScreen(tester, tefilla: orphan);
    expect(find.text('רק הוראה'), findsNothing);
    expect(find.text('הקדמה'), findsNothing);
    await pumpScreen(tester, tefilla: orphan, preferences: {PreferenceKeys.showInstructions: true});
    expect(find.text('רק הוראה'), findsOneWidget);
    expect(find.text('הקדמה'), findsOneWidget);
  });

  testWidgets('translation below the Hebrew', (tester) async {
    await pumpScreen(tester);
    final hebrew = tester.getRect(find.text('מודה אני לפניך'));
    final english = tester.getRect(find.text('I give thanks'));
    expect(english.top, greaterThanOrEqualTo(hebrew.bottom));
    final style = richTextContaining(tester, 'I give thanks').textSpan!.style!;
    final hebrewStyle = richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!;
    expect(style.fontSize, closeTo(hebrewStyle.fontSize! * 0.75, 0.001));
  });

  testWidgets('side by side with Hebrew right', (tester) async {
    await pumpScreen(tester, preferences: {PreferenceKeys.translationLayout: 'SIDE_HEBREW_RIGHT'});
    final hebrew = tester.getRect(find.text('מודה אני לפניך'));
    final english = tester.getRect(find.text('I give thanks'));
    expect(hebrew.left, greaterThan(english.right));
    expect(hebrew.top, english.top);
  });

  testWidgets('side by side with Hebrew left', (tester) async {
    await pumpScreen(tester, preferences: {PreferenceKeys.translationLayout: 'SIDE_HEBREW_LEFT'});
    final hebrew = tester.getRect(find.text('מודה אני לפניך'));
    final english = tester.getRect(find.text('I give thanks'));
    expect(english.left, greaterThan(hebrew.right));
    expect(hebrew.top, english.top);
  });

  testWidgets('translation hidden by preference', (tester) async {
    await pumpScreen(tester, preferences: {PreferenceKeys.showTranslation: false});
    expect(find.text('I give thanks'), findsNothing);
    expect(find.text('מודה אני לפניך'), findsOneWidget);
  });

  testWidgets('overflow menu toggles translation and instructions', (tester) async {
    final harness = await pumpScreen(tester);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide translation'));
    await tester.pumpAndSettle();
    expect(harness.repository.current.showTranslation, isFalse);
    expect(find.text('I give thanks'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show instructions'));
    await tester.pumpAndSettle();
    expect(harness.repository.current.showInstructions, isTrue);
    expect(find.text('הוראה לפני'), findsOneWidget);
  });

  testWidgets('overflow has no translation item when the tefilla has no translation', (tester) async {
    const hebrewOnly = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [TefillaSection(title: 'א', paragraphs: [TefillaParagraph(he: 'ב')])],
    );
    await pumpScreen(tester, tefilla: hebrewOnly);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text('Hide translation'), findsNothing);
    expect(find.text('Show instructions'), findsOneWidget);
  });

  testWidgets('Omer banner on the Omer section', (tester) async {
    await pumpScreen(tester, liturgy: ruling(omerCount: 12));
    expect(find.text('Today is day 12 of the Omer · היום 12 לעומר'), findsOneWidget);
    final banner = richTextContaining(tester, 'of the Omer');
    final spans = (banner.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(spans.firstWhere((span) => span.text == 'היום 12 לעומר').style!.fontFamily, 'Shofar');
    expect((banner.textSpan! as TextSpan).style?.fontFamily, isNull);
  });

  testWidgets('no Omer banner outside the Omer', (tester) async {
    await pumpScreen(tester, liturgy: ruling());
    expect(find.textContaining('of the Omer'), findsNothing);
  });

  testWidgets('recently switched paragraph is bold and others are not', (tester) async {
    await pumpScreen(
      tester,
      liturgy: ruling(notSaid: {TefillaCondition.moridHatal}, recentlySwitched: {TefillaCondition.mashivHaruach}),
    );
    expect(richTextContaining(tester, 'משיב הרוח').textSpan!.style!.fontWeight, FontWeight.bold);
    expect(richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!.fontWeight, isNot(FontWeight.bold));
    expect(find.text('מוריד הטל'), findsNothing);
  });

  List<TextSpan> spansOf(Text text) => [
        text.textSpan! as TextSpan,
        ...(text.textSpan! as TextSpan).children!.cast<TextSpan>(),
      ];

  String? familyOf(WidgetTester tester, Text text, TextSpan span) {
    final root = text.textSpan! as TextSpan;
    return span.style?.fontFamily ?? root.style?.fontFamily ?? text.style?.fontFamily;
  }

  void expectHebrewFamily(WidgetTester tester, String? family) {
    final hebrew = richTextContaining(tester, 'מודה אני לפניך');
    for (final span in spansOf(hebrew)) {
      expect(familyOf(tester, hebrew, span), family);
    }
    final bold = (hebrew.textSpan! as TextSpan).children!.cast<TextSpan>().firstWhere((span) => span.text == 'מודה');
    expect(bold.style!.fontWeight, FontWeight.bold);
    final english = richTextContaining(tester, 'I give thanks');
    for (final span in spansOf(english)) {
      expect(familyOf(tester, english, span), isNull);
    }
    final title = tester.widget<Text>(find.text('מודה אני').first);
    expect(title.style!.fontFamily, family);
    if (family != null) expect(tester.widget<Text>(find.text('Shacharit')).style?.fontFamily, isNot(family));
  }

  testWidgets('the default Hebrew font reaches Hebrew spans and section titles but not English', (tester) async {
    await pumpScreen(tester);
    expect(HebrewFont.shofar.fontFamily, 'Shofar');
    expectHebrewFamily(tester, 'Shofar');
  });

  testWidgets('a stored Hebrew font is used and the drawer titles follow it', (tester) async {
    await pumpScreen(tester, preferences: {'hebrew_font': 'TAAMEY_DAVID_CLM'});
    expectHebrewFamily(tester, 'TaameyDavidCLM');
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();
    final drawerTitle = tester.widget<Text>(
      find.descendant(of: find.byType(SectionDrawer), matching: find.text('גבורות')),
    );
    expect(drawerTitle.style!.fontFamily, 'TaameyDavidCLM');
  });

  testWidgets('changing the Hebrew font updates an open tefilla', (tester) async {
    final harness = await pumpScreen(tester);
    expectHebrewFamily(tester, 'Shofar');
    for (final font in [HebrewFont.keterYg, HebrewFont.taameyD, HebrewFont.system]) {
      await harness.container.read(preferencesProvider.notifier).setHebrewFont(font);
      await tester.pumpAndSettle();
      expectHebrewFamily(tester, font.fontFamily);
      final hebrew = richTextContaining(tester, 'מודה אני לפניך');
      expect((hebrew.textSpan! as TextSpan).style!.height, font.lineHeight);
    }
    expect(find.text('מודה אני לפניך'), findsOneWidget);
  });

  testWidgets('sections not said today are absent from the list and the section drawer', (tester) async {
    await pumpScreen(tester, liturgy: ruling(notSaid: {TefillaCondition.tachanun}));
    expect(find.text('ויאמר דוד'), findsNothing);
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();
    final drawer = find.byType(SectionDrawer);
    expect(drawer, findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('מודה אני')), findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('גבורות')), findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('תחנון')), findsNothing);
  });

  testWidgets('section drawer jumps to a far section', (tester) async {
    final long = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        for (var i = 0; i < 40; i++)
          TefillaSection(
            title: 'פרק $i',
            paragraphs: [for (var j = 0; j < 5; j++) TefillaParagraph(he: 'טקסט $i $j ' * 20)],
          ),
      ],
    );
    await pumpScreen(tester, tefilla: long);
    expect(find.text('פרק 35'), findsNothing);
    await tester.tap(find.byIcon(Icons.format_list_bulleted));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 35')),
      200,
      scrollable: find.descendant(of: find.byType(SectionDrawer), matching: find.byType(Scrollable)),
    );
    await tester.tap(find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 35')));
    await tester.pumpAndSettle();
    expect(find.byType(SectionDrawer), findsNothing);
    final header = find.text('פרק 35');
    expect(header, findsOneWidget);
    final appBarBottom = tester.getRect(find.byType(AppBar)).bottom;
    expect(tester.getRect(header).top, closeTo(appBarBottom + 8, 2));
  });

  testWidgets('pinch zooms live and persists the size once at the end', (tester) async {
    final harness = await pumpScreen(tester);
    final center = tester.getCenter(find.text('מודה אני לפניך'));
    final first = await tester.startGesture(center - const Offset(0, 40));
    final second = await tester.startGesture(center + const Offset(0, 40));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await first.moveBy(const Offset(0, -8));
      await second.moveBy(const Offset(0, 8));
      await tester.pump();
    }
    final live = richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!.fontSize!;
    expect(live, greaterThan(16));
    expect(harness.repository.current.textSize, 16);
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(harness.repository.current.textSize, closeTo(live, 0.1));
    expect(richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!.fontSize, closeTo(live, 0.1));
  });

  testWidgets('pinch updates do not rebuild the list itself', (tester) async {
    await pumpScreen(tester);
    final list = tester.widget(find.byType(SuperListView));
    final center = tester.getCenter(find.text('מודה אני לפניך'));
    final first = await tester.startGesture(center - const Offset(0, 40));
    final second = await tester.startGesture(center + const Offset(0, 40));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await first.moveBy(const Offset(0, -8));
      await second.moveBy(const Offset(0, 8));
      await tester.pump();
      expect(identical(tester.widget(find.byType(SuperListView)), list), isTrue);
    }
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
  });

  testWidgets('revealed instructions survive a re-rule', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = PreferencesRepository(await SharedPreferences.getInstance());
    final liturgy = StateProvider<LiturgyRuling?>((ref) => ruling());
    final container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(repository),
        visibleTefillaProvider(TefillaType.shacharit).overrideWith(
          (ref) async => buildVisibleTefilla(fixture, ref.watch(liturgy)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const TefillaScreen(type: TefillaType.shacharit)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('ברוך אתה לעולם'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show instructions'));
    await tester.pumpAndSettle();
    expect(find.text('הוראה לפני'), findsOneWidget);
    expect(find.text('ויאמר דוד'), findsOneWidget);

    container.read(liturgy.notifier).state = ruling(notSaid: {TefillaCondition.tachanun});
    await tester.pumpAndSettle();
    expect(find.text('ויאמר דוד'), findsNothing);
    expect(find.text('הוראה לפני'), findsOneWidget);
    expect(find.text('ברוך אתה בלחש לעולם'), findsOneWidget);
  });

  testWidgets('pinch clamps to the maximum text size', (tester) async {
    final harness = await pumpScreen(tester);
    final center = tester.getCenter(find.text('מודה אני לפניך'));
    final first = await tester.startGesture(center - const Offset(0, 5));
    final second = await tester.startGesture(center + const Offset(0, 5));
    await first.moveBy(const Offset(0, -200));
    await second.moveBy(const Offset(0, 200));
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(harness.repository.current.textSize, 72);
  });

  testWidgets('loading then error state with retry', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = PreferencesRepository(await SharedPreferences.getInstance());
    var attempts = 0;
    final container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(repository),
        visibleTefillaProvider(TefillaType.mincha).overrideWith((ref) async {
          attempts++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          throw StateError('missing');
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const TefillaScreen(type: TefillaType.mincha)),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 20));
    expect(find.text('Could not load tefilla'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle(const Duration(milliseconds: 20));
    expect(attempts, greaterThanOrEqualTo(2));
  });
}
