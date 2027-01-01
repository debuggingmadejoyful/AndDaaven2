import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/davening_location.dart';
import 'package:davening/data/calendar/jewish_date_provider.dart';
import 'package:davening/data/calendar/kosher_support.dart';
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
import 'package:davening/ui/tefilla/tefilla_paragraph_view.dart';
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
    await pumpScreen(tester, preferences: {PreferenceKeys.showTranslation: true});
    expect(find.text('Shacharit'), findsOneWidget);
    expect(find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('מודה אני')), findsOneWidget);
    expect(find.text('מודה אני לפניך'), findsOneWidget);
    expect(find.text('I give thanks'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Test source · Test translation'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Test source · Test translation'), findsOneWidget);
  });

  testWidgets('defaults show instructions in English only while hiding prayer translation', (tester) async {
    const withUntranslated = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'מודה אני',
          paragraphs: [
            TefillaParagraph(he: 'הוראה באנגלית', en: 'English instruction', instruction: true),
            TefillaParagraph(he: 'הוראה ללא תרגום', instruction: true),
            TefillaParagraph(he: 'מודה אני לפניך', en: 'I give thanks'),
          ],
        ),
      ],
    );
    await pumpScreen(tester, tefilla: withUntranslated);
    expect(find.text('I give thanks'), findsNothing);
    expect(find.text('מודה אני לפניך'), findsOneWidget);
    expect(find.text('English instruction'), findsOneWidget);
    expect(find.text('הוראה באנגלית'), findsNothing);
    expect(find.text('הוראה ללא תרגום'), findsOneWidget);
  });

  testWidgets('instructions show in Hebrew when Instructions in English is off', (tester) async {
    await pumpScreen(
      tester,
      preferences: {
        PreferenceKeys.showTranslation: false,
        PreferenceKeys.showInstructions: true,
        PreferenceKeys.showInstructionsInEnglish: false,
      },
    );
    expect(find.text('הוראה לפני'), findsOneWidget);
    expect(find.text('Instruction before'), findsNothing);
  });

  testWidgets('instructions are hidden when Show instructions is off', (tester) async {
    await pumpScreen(
      tester,
      preferences: {PreferenceKeys.showTranslation: true, PreferenceKeys.showInstructions: false},
    );
    expect(find.text('הוראה לפני'), findsNothing);
    expect(find.text('Instruction before'), findsNothing);
    expect(find.textContaining('בלחש'), findsNothing);
    expect(find.text('ברוך אתה לעולם'), findsOneWidget);
    expect(find.text('Blessed forever'), findsOneWidget);
  });

  testWidgets('long-press reveals and hides one paragraph\'s instructions', (tester) async {
    await pumpScreen(
      tester,
      preferences: {PreferenceKeys.showTranslation: true, PreferenceKeys.showInstructions: false},
    );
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
    await pumpScreen(tester, preferences: {PreferenceKeys.showInstructions: false});
    await tester.longPress(find.text('מודה אני לפניך'));
    await tester.pumpAndSettle();
    expect(find.text('Show instructions'), findsNothing);
    expect(find.byType(MenuItemButton), findsNothing);
  });

  testWidgets('with Show instructions on everything is shown and long-press has no menu', (tester) async {
    await pumpScreen(
      tester,
      preferences: {PreferenceKeys.showTranslation: true, PreferenceKeys.showInstructions: true},
    );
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
    await pumpScreen(tester, tefilla: orphan, preferences: {PreferenceKeys.showInstructions: false});
    expect(find.text('רק הוראה'), findsNothing);
    expect(find.text('הקדמה'), findsNothing);
    await pumpScreen(tester, tefilla: orphan, preferences: {PreferenceKeys.showInstructions: true});
    expect(find.text('רק הוראה'), findsOneWidget);
    expect(find.text('הקדמה'), findsOneWidget);
  });

  testWidgets('translation below the Hebrew', (tester) async {
    await pumpScreen(tester, preferences: {PreferenceKeys.showTranslation: true});
    final hebrew = tester.getRect(find.text('מודה אני לפניך'));
    final english = tester.getRect(find.text('I give thanks'));
    expect(english.top, greaterThanOrEqualTo(hebrew.bottom));
    final style = richTextContaining(tester, 'I give thanks').textSpan!.style!;
    final hebrewStyle = richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!;
    expect(style.fontSize, closeTo(hebrewStyle.fontSize! * 0.75, 0.001));
  });

  testWidgets('side by side with Hebrew right', (tester) async {
    await pumpScreen(
      tester,
      preferences: {
        PreferenceKeys.showTranslation: true,
        PreferenceKeys.translationLayout: 'SIDE_HEBREW_RIGHT',
      },
    );
    final hebrew = tester.getRect(find.text('מודה אני לפניך'));
    final english = tester.getRect(find.text('I give thanks'));
    expect(hebrew.left, greaterThan(english.right));
    expect(hebrew.top, english.top);
  });

  testWidgets('side by side with Hebrew left', (tester) async {
    await pumpScreen(
      tester,
      preferences: {
        PreferenceKeys.showTranslation: true,
        PreferenceKeys.translationLayout: 'SIDE_HEBREW_LEFT',
      },
    );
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
    final harness = await pumpScreen(
      tester,
      preferences: {PreferenceKeys.showTranslation: true, PreferenceKeys.showInstructions: false},
    );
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
    expect(find.text('Instruction before'), findsOneWidget);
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
    expect(find.text('Show translation'), findsNothing);
    expect(find.text('Hide instructions'), findsOneWidget);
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
    await pumpScreen(tester, preferences: {PreferenceKeys.showTranslation: true});
    expect(HebrewFont.shofar.fontFamily, 'Shofar');
    expectHebrewFamily(tester, 'Shofar');
  });

  testWidgets('a stored Hebrew font is used and the drawer titles follow it', (tester) async {
    await pumpScreen(
      tester,
      preferences: {PreferenceKeys.showTranslation: true, 'hebrew_font': 'TAAMEY_DAVID_CLM'},
    );
    expectHebrewFamily(tester, 'TaameyDavidCLM');
    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    final drawerTitle = tester.widget<Text>(
      find.descendant(of: find.byType(SectionDrawer), matching: find.text('גבורות')),
    );
    expect(drawerTitle.style!.fontFamily, 'TaameyDavidCLM');
  });

  testWidgets('changing the Hebrew font updates an open tefilla', (tester) async {
    final harness = await pumpScreen(tester, preferences: {PreferenceKeys.showTranslation: true});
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
    await tester.tap(find.byIcon(Icons.toc));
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
    await pumpScreen(
      tester,
      tefilla: long,
      preferences: {PreferenceKeys.showTranslation: true},
    );
    expect(find.text('פרק 35'), findsNothing);
    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 35')),
      200,
      scrollable: find.descendant(of: find.byType(SectionDrawer), matching: find.byType(Scrollable)),
    );
    await tester.tap(find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 35')));
    await tester.pumpAndSettle();
    expect(find.byType(SectionDrawer), findsNothing);
    final header = find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('פרק 35'));
    expect(header, findsOneWidget);
    final appBarBottom = tester.getRect(find.byType(AppBar)).bottom;
    expect(
      tester.getRect(find.ancestor(of: header, matching: find.byType(TefillaSectionHeader))).top,
      closeTo(appBarBottom, 2),
    );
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
    SharedPreferences.setMockInitialValues({
      PreferenceKeys.showTranslation: true,
      PreferenceKeys.showInstructions: false,
    });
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

  testWidgets('uses a single Scaffold without left drawer or bottom nav, places sections button left of overflow, and constrains reading width', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpScreen(tester);
    expect(find.byType(Scaffold), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.drawer, isNull);
    expect(scaffold.bottomNavigationBar, isNull);
    expect(find.byType(NavigationBar), findsNothing);

    final sectionsButton = find.byKey(const ValueKey('tefilla-sections-button'));
    final overflowButton = find.byIcon(Icons.more_vert);
    expect(sectionsButton, findsOneWidget);
    expect(overflowButton, findsOneWidget);
    expect(tester.getRect(sectionsButton).right, lessThanOrEqualTo(tester.getRect(overflowButton).left));

    final paragraphRect = tester.getRect(find.byType(TefillaParagraphView).first);
    expect(paragraphRect.width, lessThanOrEqualTo(720));
    expect(paragraphRect.left, greaterThan(0));
  });

  testWidgets('section drawer shows English titles when enabled and highlights active section', (tester) async {
    final withTitles = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'מודה אני',
          titleEn: 'Modeh Ani',
          paragraphs: [
            for (var i = 0; i < 12; i++)
              TefillaParagraph(he: 'מודה אני לפניך $i ' * 8, en: 'I give thanks $i ' * 8),
          ],
        ),
        TefillaSection(
          title: 'אשרי',
          titleEn: 'Ashrei',
          paragraphs: [
            for (var i = 0; i < 12; i++)
              TefillaParagraph(he: 'אשרי יושבי ביתך $i ' * 8, en: 'Happy are those $i ' * 8),
          ],
        ),
      ],
    );
    final harness = await pumpScreen(
      tester,
      tefilla: withTitles,
      preferences: {PreferenceKeys.showTranslation: true},
    );
    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();

    final drawer = find.byType(SectionDrawer);
    expect(find.descendant(of: drawer, matching: find.text('Modeh Ani')), findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('Ashrei')), findsOneWidget);

    final scheme = Theme.of(tester.element(drawer)).colorScheme;
    final firstMaterial = tester.widget<Material>(
      find.ancestor(of: find.text('Modeh Ani'), matching: find.byType(Material)).first,
    );
    final secondMaterial = tester.widget<Material>(
      find.ancestor(of: find.text('Ashrei'), matching: find.byType(Material)).first,
    );
    expect(firstMaterial.color, scheme.secondaryContainer);
    expect(secondMaterial.color, Colors.transparent);

    await tester.tap(find.descendant(of: drawer, matching: find.text('Ashrei')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    final updatedSecond = tester.widget<Material>(
      find.ancestor(of: find.text('Ashrei'), matching: find.byType(Material)).first,
    );
    expect(updatedSecond.color, scheme.secondaryContainer);

    Navigator.of(tester.element(drawer)).pop();
    await tester.pumpAndSettle();
    await harness.container.read(preferencesProvider.notifier).setShowTranslation(false);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(SectionDrawer), matching: find.text('Modeh Ani')), findsNothing);
  });

  testWidgets('session scroll memory restores position when reopening the tefilla', (tester) async {
    final long = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        for (var i = 0; i < 30; i++)
          TefillaSection(
            title: 'פרק $i',
            paragraphs: [for (var j = 0; j < 4; j++) TefillaParagraph(he: 'טקסט $i $j ' * 15)],
          ),
      ],
    );
    SharedPreferences.setMockInitialValues({});
    final repository = PreferencesRepository(await SharedPreferences.getInstance());
    final visible = buildVisibleTefilla(long, null);
    final container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(repository),
        visibleTefillaProvider(TefillaType.shacharit).overrideWith((ref) async => visible),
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

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    final section20 = find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 20'));
    await tester.scrollUntilVisible(
      section20,
      200,
      scrollable: find.descendant(of: find.byType(SectionDrawer), matching: find.byType(Scrollable)),
    );
    await tester.ensureVisible(section20);
    await tester.pumpAndSettle();
    await tester.tap(section20);
    await tester.pumpAndSettle();

    final savedAnchor = container.read(tefillaScrollMemoryProvider)[TefillaType.shacharit];
    expect(savedAnchor, isNotNull);
    expect(savedAnchor!.order, greaterThan(0));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.light, home: const TefillaScreen(type: TefillaType.shacharit)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('פרק 20'), findsOneWidget);
  });

  testWidgets('app lifecycle pause flushes scroll position and restores after cold restart', (tester) async {
    final long = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        for (var i = 0; i < 40; i++)
          TefillaSection(
            title: 'פרק $i',
            paragraphs: [
              TefillaParagraph(he: 'שורה ראשונה $i'),
              TefillaParagraph(he: 'שורה שנייה $i'),
            ],
          ),
      ],
    );
    final now = DateTime.utc(2026, 12, 30, 8, 0);
    SharedPreferences.setMockInitialValues({'onboarding_done': true});
    final firstPrefs = await PreferencesRepository.load();
    await firstPrefs.setActiveTefilla(TefillaType.shacharit, now);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesRepositoryProvider.overrideWithValue(firstPrefs),
          clockProvider.overrideWithValue(() => now),
          tefillaProvider(TefillaType.shacharit).overrideWith((ref) async => long),
          visibleTefillaProvider(TefillaType.shacharit).overrideWith((ref) async => buildVisibleTefilla(long, null)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const TefillaScreen(type: TefillaType.shacharit)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    final section20 = find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 20'));
    await tester.scrollUntilVisible(
      section20,
      200,
      scrollable: find.descendant(of: find.byType(SectionDrawer), matching: find.byType(Scrollable)),
    );
    await tester.ensureVisible(section20);
    await tester.pumpAndSettle();
    await tester.tap(section20);
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    final restartedPrefs = await PreferencesRepository.load();
    expect(restartedPrefs.readActiveTefilla(now.add(const Duration(minutes: 10))), TefillaType.shacharit);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesRepositoryProvider.overrideWithValue(restartedPrefs),
          clockProvider.overrideWithValue(() => now.add(const Duration(minutes: 10))),
          tefillaProvider(TefillaType.shacharit).overrideWith((ref) async => long),
          visibleTefillaProvider(TefillaType.shacharit).overrideWith((ref) async => buildVisibleTefilla(long, null)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const TefillaScreen(type: TefillaType.shacharit)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('פרק 20')), findsOneWidget);
  });

  testWidgets('hiding translation keeps anchored section visible near top of viewport', (tester) async {
    final long = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        for (var i = 0; i < 20; i++)
          TefillaSection(
            title: 'פרק $i',
            paragraphs: [
              for (var j = 0; j < 4; j++)
                TefillaParagraph(
                  he: 'פסוק $i $j ' * 12,
                  en: 'Translation line $i $j ' * 15,
                ),
            ],
          ),
      ],
    );
    await pumpScreen(
      tester,
      tefilla: long,
      preferences: {PreferenceKeys.showTranslation: true},
    );
    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    final targetDrawerItem = find.descendant(of: find.byType(SectionDrawer), matching: find.text('פרק 10'));
    await tester.scrollUntilVisible(
      targetDrawerItem,
      100,
      scrollable: find.descendant(of: find.byType(SectionDrawer), matching: find.byType(Scrollable)),
    );
    await tester.ensureVisible(targetDrawerItem);
    await tester.pumpAndSettle();
    await tester.tap(targetDrawerItem);
    await tester.pumpAndSettle();

    await tester.drag(find.byType(SuperListView), const Offset(0, -140));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide translation'));
    await tester.pumpAndSettle();

    expect(find.text('Translation line 10 0'), findsNothing);
    final viewportTop = tester.getRect(find.byType(AppBar)).bottom;
    final matches = find.textContaining('פסוק 10');
    expect(matches, findsWidgets);
    final rects = [for (final element in matches.evaluate()) tester.getRect(find.byWidget(element.widget))];
    expect(rects.any((rect) => rect.bottom > viewportTop && rect.top < viewportTop + 120), isTrue);
  });

  testWidgets('pinch ignores a third finger and stays locked until both pinch fingers lift', (tester) async {
    final harness = await pumpScreen(tester);
    final center = tester.getCenter(find.text('מודה אני לפניך'));
    final first = await tester.startGesture(center - const Offset(0, 40));
    final second = await tester.startGesture(center + const Offset(0, 40));
    await tester.pump();
    await first.moveBy(const Offset(0, -10));
    await second.moveBy(const Offset(0, 10));
    await tester.pump();
    final afterTwo = richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!.fontSize!;

    final third = await tester.startGesture(center + const Offset(40, 120));
    await third.moveBy(const Offset(0, 150));
    await tester.pump();
    expect(richTextContaining(tester, 'מודה אני לפניך').textSpan!.style!.fontSize!, closeTo(afterTwo, 0.01));

    await first.up();
    await tester.pump();
    expect(harness.repository.current.textSize, 16);

    await second.up();
    await third.up();
    await tester.pumpAndSettle();
    expect(harness.repository.current.textSize, closeTo(afterTwo, 0.1));
  });

  testWidgets("Today's liturgy sheet summarizes active settings and badges", (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repository = PreferencesRepository(await SharedPreferences.getInstance());
    final visible = buildVisibleTefilla(fixture, ruling());
    final date = CivilDate(2026, 4, 15);
    final jc = jewishCalendarFor(date, inIsrael: false);
    final day = LiturgicalDay(
      jewishCalendar: jc,
      gregorianDate: date,
      hebrewDate: 'כ״ז נִיסָן תשפ״ו',
      englishDate: '27 Nissan 5786',
      parsha: 'Shemini',
      inIsrael: false,
      location: const DaveningLocation(
        description: 'New York',
        latitude: 40.65,
        longitude: -73.95,
        elevationMeters: 10,
        timeZone: null,
        inIsrael: false,
      ),
      nextRolloverAt: DateTime.utc(2026, 4, 15, 23, 30),
    );
    final container = ProviderContainer(
      overrides: [
        preferencesRepositoryProvider.overrideWithValue(repository),
        visibleTefillaProvider(TefillaType.shacharit).overrideWith((ref) async => visible),
        liturgicalDayProvider.overrideWith((ref) => Stream.value(day)),
        rulingProvider(TefillaType.shacharit).overrideWith(
          (ref) async => ruling(
            omerCount: 12,
            notSaid: {TefillaCondition.tachanun, TefillaCondition.shabbat, TefillaCondition.yomTov},
          ),
        ),
        rulingProvider(TefillaType.mincha).overrideWith((ref) async => ruling()),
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

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Today's davening"));
    await tester.pumpAndSettle();

    expect(find.text("Today's davening"), findsOneWidget);
    expect(find.text('Davening location'), findsOneWidget);
    expect(find.text('כ״ז נִיסָן תשפ״ו'), findsOneWidget);
    expect(find.text('Ashkenaz'), findsOneWidget);
    expect(find.text('Automatic (from location) (Diaspora)'), findsOneWidget);
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Day 12 of the Omer'), findsOneWidget);
    expect(find.text('No Tachanun'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('paragraphs with hidden instructions show a subtle accent bar', (tester) async {
    await pumpScreen(tester, preferences: {PreferenceKeys.showInstructions: false});
    final withInstructions = find.ancestor(
      of: find.text('ברוך אתה לעולם'),
      matching: find.byType(TefillaParagraphView),
    );
    final withoutInstructions = find.ancestor(
      of: find.text('מודה אני לפניך'),
      matching: find.byType(TefillaParagraphView),
    );
    expect(find.descendant(of: withInstructions, matching: find.byType(Positioned)), findsOneWidget);
    expect(find.descendant(of: withoutInstructions, matching: find.byType(Positioned)), findsNothing);

    await pumpScreen(tester, preferences: {PreferenceKeys.showInstructions: true});
    final revealedParagraph = find.ancestor(
      of: find.text('ברוך אתה בלחש לעולם'),
      matching: find.byType(TefillaParagraphView),
    );
    expect(find.descendant(of: revealedParagraph, matching: find.byType(Positioned)), findsNothing);
  });

  testWidgets('concise instructions expand and collapse inline in English-only mode', (tester) async {
    const withShort = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'עלינו',
          paragraphs: [
            TefillaParagraph(
              he: 'הוראה ארוכה בעברית עם הרבה פרטים',
              en: 'Very long English instruction explaining the full custom in detail.',
              shortHe: 'הוראה קצרה',
              shortEn: 'Stand for Aleinu.',
              instruction: true,
            ),
            TefillaParagraph(
              he: 'הוראה רגילה',
              en: 'Plain short instruction',
              instruction: true,
            ),
            TefillaParagraph(he: 'עלינו לשבח', en: 'It is our duty'),
          ],
        ),
      ],
    );
    await pumpScreen(tester, tefilla: withShort);
    expect(find.text('Stand for Aleinu.'), findsOneWidget);
    expect(find.text('Very long English instruction explaining the full custom in detail.'), findsNothing);
    expect(find.text('Plain short instruction'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    expect(find.byIcon(Icons.expand_less), findsNothing);

    await tester.tap(find.text('Stand for Aleinu.'));
    await tester.pumpAndSettle();
    expect(find.text('Very long English instruction explaining the full custom in detail.'), findsOneWidget);
    expect(find.text('Stand for Aleinu.'), findsNothing);
    expect(find.byIcon(Icons.expand_less), findsOneWidget);

    await tester.tap(find.text('Very long English instruction explaining the full custom in detail.'));
    await tester.pumpAndSettle();
    expect(find.text('Stand for Aleinu.'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
  });

  testWidgets('expandable indicator only appears when the active language has a short version', (tester) async {
    const heOnlyShort = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'ברכת המזון',
          paragraphs: [
            TefillaParagraph(
              he: 'הוראה ארוכה מאוד בעברית בלבד',
              en: 'Third blessing',
              shortHe: 'ברכה שלישית',
              instruction: true,
            ),
            TefillaParagraph(he: 'רחם נא', en: 'Have mercy'),
          ],
        ),
      ],
    );
    await pumpScreen(
      tester,
      tefilla: heOnlyShort,
      preferences: {
        PreferenceKeys.showTranslation: false,
        PreferenceKeys.showInstructionsInEnglish: true,
      },
    );
    expect(find.text('Third blessing'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsNothing);

    await pumpScreen(
      tester,
      tefilla: heOnlyShort,
      preferences: {
        PreferenceKeys.showTranslation: false,
        PreferenceKeys.showInstructionsInEnglish: false,
      },
    );
    expect(find.text('ברכה שלישית'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    await tester.tap(find.text('ברכה שלישית'));
    await tester.pumpAndSettle();
    expect(find.text('הוראה ארוכה מאוד בעברית בלבד'), findsOneWidget);
    expect(find.byIcon(Icons.expand_less), findsOneWidget);
    await tester.tap(find.text('הוראה ארוכה מאוד בעברית בלבד'));
    await tester.pumpAndSettle();
    expect(find.text('ברכה שלישית'), findsOneWidget);

    await pumpScreen(
      tester,
      tefilla: heOnlyShort,
      preferences: {PreferenceKeys.showTranslation: true},
    );
    expect(find.text('ברכה שלישית'), findsOneWidget);
    expect(find.text('Third blessing'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    await tester.tap(find.text('ברכה שלישית'));
    await tester.pumpAndSettle();
    expect(find.text('הוראה ארוכה מאוד בעברית בלבד'), findsOneWidget);
    expect(find.text('Third blessing'), findsOneWidget);
  });

  testWidgets('peeked hidden instructions can still expand inline on tap', (tester) async {
    const withShort = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'שמע',
          paragraphs: [
            TefillaParagraph(
              he: 'הוראה ארוכה',
              en: 'Full detailed instruction',
              shortHe: 'קצר',
              shortEn: 'Short cue',
              instruction: true,
            ),
            TefillaParagraph(he: 'שמע ישראל', en: 'Hear O Israel'),
          ],
        ),
      ],
    );
    await pumpScreen(
      tester,
      tefilla: withShort,
      preferences: {PreferenceKeys.showInstructions: false},
    );
    await tester.longPress(find.text('שמע ישראל'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show instructions'));
    await tester.pumpAndSettle();
    expect(find.text('Short cue'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);

    await tester.tap(find.text('Short cue'));
    await tester.pumpAndSettle();
    expect(find.text('Full detailed instruction'), findsOneWidget);
    expect(find.byIcon(Icons.expand_less), findsOneWidget);
  });

  testWidgets('hidden instructions stay behind the peek bar when Show instructions is on', (tester) async {
    const withHidden = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'למנצח',
          paragraphs: [
            TefillaParagraph(
              he: 'הוראה רגילה',
              en: 'Visible instruction',
              instruction: true,
            ),
            TefillaParagraph(
              he: 'הערה ארוכה מוסתרת',
              en: 'Background commentary hidden by default',
              instruction: true,
              hidden: true,
            ),
            TefillaParagraph(he: 'למנצח מזמור לדוד', en: 'For the conductor'),
          ],
        ),
        TefillaSection(
          title: 'מוסתר בלבד',
          paragraphs: [
            TefillaParagraph(he: 'רק הערה מוסתרת', instruction: true, hidden: true),
          ],
        ),
      ],
    );
    await pumpScreen(tester, tefilla: withHidden);
    expect(find.text('Visible instruction'), findsOneWidget);
    expect(find.text('Background commentary hidden by default'), findsNothing);
    expect(find.text('מוסתר בלבד'), findsNothing);

    final paragraphView = find.ancestor(
      of: find.text('למנצח מזמור לדוד'),
      matching: find.byType(TefillaParagraphView),
    );
    expect(find.descendant(of: paragraphView, matching: find.byType(Positioned)), findsOneWidget);

    await tester.longPress(find.text('למנצח מזמור לדוד'));
    await tester.pumpAndSettle();
    expect(find.text('Show hidden instructions'), findsOneWidget);
    await tester.tap(find.text('Show hidden instructions'));
    await tester.pumpAndSettle();
    expect(find.text('Background commentary hidden by default'), findsOneWidget);
    expect(find.descendant(of: paragraphView, matching: find.byType(Positioned)), findsNothing);

    await tester.longPress(find.text('למנצח מזמור לדוד'));
    await tester.pumpAndSettle();
    expect(find.text('Hide hidden instructions'), findsOneWidget);
    await tester.tap(find.text('Hide hidden instructions'));
    await tester.pumpAndSettle();
    expect(find.text('Background commentary hidden by default'), findsNothing);
    expect(find.descendant(of: paragraphView, matching: find.byType(Positioned)), findsOneWidget);
  });

  testWidgets('heading paragraphs stay visible when Show instructions is off and style as headings', (tester) async {
    const withHeading = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        TefillaSection(
          title: 'שש זכירות',
          paragraphs: [
            TefillaParagraph(he: 'זכירת יציאת מצרים', en: 'The Exodus', heading: true),
            TefillaParagraph(he: 'למען תזכור את יום צאתך', en: 'So that you remember'),
          ],
        ),
      ],
    );
    await pumpScreen(
      tester,
      tefilla: withHeading,
      preferences: {
        PreferenceKeys.showInstructions: false,
        PreferenceKeys.showTranslation: false,
      },
    );
    expect(find.text('זכירת יציאת מצרים'), findsOneWidget);
    expect(find.text('The Exodus'), findsNothing);
    final headingStyle = richTextContaining(tester, 'זכירת יציאת מצרים').textSpan!.style!;
    expect(headingStyle.color, AppTheme.light.colorScheme.primary);
    expect(headingStyle.fontWeight, FontWeight.w600);

    await pumpScreen(
      tester,
      tefilla: withHeading,
      preferences: {
        PreferenceKeys.showInstructions: false,
        PreferenceKeys.showTranslation: true,
      },
    );
    expect(find.text('זכירת יציאת מצרים'), findsOneWidget);
    expect(find.text('The Exodus'), findsOneWidget);
  });

  const groupedFixture = Tefilla(
    type: TefillaType.shacharit,
    nusach: Nusach.ashkenaz,
    sections: [
      TefillaSection(
        title: 'מודה אני',
        titleEn: 'Modeh Ani',
        drawerHidden: true,
        paragraphs: [TefillaParagraph(he: 'טקסט מודה אני', en: 'Text Modeh Ani')],
      ),
      TefillaSection(
        title: 'אשרי',
        titleEn: 'Ashrei',
        group: 'group_songs',
        groupTitle: 'פסוקי דזמרה',
        groupTitleEn: "Pesukei D'Zimra",
        paragraphs: [TefillaParagraph(he: 'טקסט אשרי', en: 'Text Ashrei')],
      ),
      TefillaSection(
        title: 'הללויה',
        titleEn: 'Halleluyah',
        group: 'group_songs',
        groupTitle: 'פסוקי דזמרה',
        groupTitleEn: "Pesukei D'Zimra",
        paragraphs: [TefillaParagraph(he: 'טקסט הללויה', en: 'Text Halleluyah')],
      ),
      TefillaSection(
        title: 'שמע',
        titleEn: 'Shema',
        group: 'group_shema',
        paragraphs: [TefillaParagraph(he: 'טקסט שמע', en: 'Text Shema')],
      ),
    ],
  );

  testWidgets('grouped sections collapse in SectionDrawer and drawerHidden stays off drawer', (tester) async {
    await pumpScreen(
      tester,
      tefilla: groupedFixture,
      preferences: {PreferenceKeys.showTranslation: true},
    );

    expect(find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('מודה אני')), findsOneWidget);
    expect(find.text('טקסט מודה אני'), findsOneWidget);
    expect(find.text('אשרי'), findsOneWidget);
    expect(find.text('טקסט אשרי'), findsOneWidget);
    expect(find.text('הללויה'), findsOneWidget);
    expect(find.text('טקסט הללויה'), findsOneWidget);
    expect(find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('שמע')), findsOneWidget);
    expect(find.text('טקסט שמע'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();

    final drawer = find.byType(SectionDrawer);
    expect(drawer, findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('מודה אני')), findsNothing);
    expect(find.descendant(of: drawer, matching: find.text('פסוקי דזמרה')), findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text("Pesukei D'Zimra")), findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('אשרי')), findsNothing);
    expect(find.descendant(of: drawer, matching: find.text('הללויה')), findsNothing);
    expect(find.descendant(of: drawer, matching: find.text('שמע')), findsOneWidget);
  });

  testWidgets('drawer Edit mode toggles groups off and back on with persistence', (tester) async {
    final harness = await pumpScreen(
      tester,
      tefilla: groupedFixture,
      preferences: {PreferenceKeys.showHiddenSectionStubs: false},
    );

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();

    final editButton = find.byKey(const ValueKey('section-drawer-edit'));
    expect(find.descendant(of: editButton, matching: find.text('Edit')), findsOneWidget);
    await tester.tap(editButton);
    await tester.pumpAndSettle();

    expect(find.text('Edit sections'), findsOneWidget);
    expect(find.descendant(of: editButton, matching: find.text('Done')), findsOneWidget);

    final songsSwitch = find.byKey(const ValueKey('drawer-toggle-group_songs'));
    final shemaSwitch = find.byKey(const ValueKey('drawer-toggle-group_shema'));
    expect(songsSwitch, findsOneWidget);
    expect(shemaSwitch, findsOneWidget);
    expect(tester.widget<Switch>(songsSwitch).value, isTrue);
    expect(tester.widget<Switch>(shemaSwitch).value, isTrue);

    await tester.tap(songsSwitch);
    await tester.pumpAndSettle();

    expect(harness.container.read(preferencesProvider).hiddenSections, contains('group_songs'));
    expect(songsSwitch, findsOneWidget);
    expect(tester.widget<Switch>(songsSwitch).value, isFalse);

    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(SectionDrawer), matching: find.text('פסוקי דזמרה')), findsNothing);

    Navigator.of(tester.element(find.byType(SectionDrawer))).pop();
    await tester.pumpAndSettle();
    expect(find.text('אשרי'), findsNothing);
    expect(find.text('טקסט אשרי'), findsNothing);
    expect(find.text('הללויה'), findsNothing);
    expect(find.text('טקסט הללויה'), findsNothing);
    expect(find.byKey(const ValueKey('hidden-stub-group_songs')), findsNothing);
    expect(find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('שמע')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(songsSwitch, findsOneWidget);
    expect(tester.widget<Switch>(songsSwitch).value, isFalse);

    await tester.tap(songsSwitch);
    await tester.pumpAndSettle();
    expect(harness.container.read(preferencesProvider).hiddenSections, isEmpty);
    expect(tester.widget<Switch>(songsSwitch).value, isTrue);

    Navigator.of(tester.element(find.byType(SectionDrawer))).pop();
    await tester.pumpAndSettle();
    expect(find.text('אשרי'), findsOneWidget);
    expect(find.text('טקסט אשרי'), findsOneWidget);
    expect(find.text('הללויה'), findsOneWidget);
    expect(find.text('טקסט הללויה'), findsOneWidget);
  });

  testWidgets('hidden group stub expands inline and collapses back without changing preferences', (tester) async {
    final harness = await pumpScreen(
      tester,
      tefilla: groupedFixture,
      preferences: {
        PreferenceKeys.showHiddenSectionStubs: true,
        PreferenceKeys.hiddenSections: 'group_songs',
      },
    );

    final stub = find.byKey(const ValueKey('hidden-stub-group_songs'));
    final collapseBar = find.byKey(const ValueKey('collapse-hidden-group_songs'));
    expect(stub, findsOneWidget);
    expect(collapseBar, findsNothing);
    expect(find.text('אשרי'), findsNothing);
    expect(find.text('טקסט אשרי'), findsNothing);
    expect(find.text('הללויה'), findsNothing);
    expect(find.text('טקסט הללויה'), findsNothing);
    expect(find.descendant(of: find.byType(TefillaSectionHeader), matching: find.text('שמע')), findsOneWidget);

    await tester.tap(stub);
    await tester.pumpAndSettle();

    expect(stub, findsNothing);
    expect(collapseBar, findsOneWidget);
    expect(find.text('אשרי'), findsOneWidget);
    expect(find.text('טקסט אשרי'), findsOneWidget);
    expect(find.text('הללויה'), findsOneWidget);
    expect(find.text('טקסט הללויה'), findsOneWidget);
    expect(harness.container.read(preferencesProvider).hiddenSections, contains('group_songs'));

    await tester.tap(collapseBar);
    await tester.pumpAndSettle();

    expect(collapseBar, findsNothing);
    expect(stub, findsOneWidget);
    expect(find.text('אשרי'), findsNothing);
    expect(find.text('טקסט אשרי'), findsNothing);
    expect(find.text('הללויה'), findsNothing);
    expect(find.text('טקסט הללויה'), findsNothing);
  });

  testWidgets('multi-section groups expand into a submenu in SectionDrawer and jump to sub-sections', (tester) async {
    await pumpScreen(
      tester,
      tefilla: groupedFixture,
      preferences: {PreferenceKeys.showTranslation: true},
    );

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();

    final drawer = find.byType(SectionDrawer);
    expect(find.byKey(const ValueKey('section-expand-group_songs')), findsOneWidget);
    expect(find.byKey(const ValueKey('section-expand-group_shema')), findsNothing);
    expect(find.descendant(of: drawer, matching: find.text('אשרי')), findsNothing);
    expect(find.descendant(of: drawer, matching: find.text('הללויה')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('section-expand-group_songs')));
    await tester.pumpAndSettle();

    expect(find.descendant(of: drawer, matching: find.text('אשרי')), findsOneWidget);
    expect(find.descendant(of: drawer, matching: find.text('הללויה')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('section-sub-group_songs::הללויה')));
    await tester.pumpAndSettle();

    expect(find.byType(SectionDrawer), findsNothing);
    expect(find.text('טקסט הללויה'), findsOneWidget);
  });

  testWidgets('drawer Edit mode expands submenus to toggle individual sub-sections', (tester) async {
    final harness = await pumpScreen(
      tester,
      tefilla: groupedFixture,
      preferences: {PreferenceKeys.showHiddenSectionStubs: false},
    );

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section-drawer-edit')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('drawer-edit-expand-group_songs')));
    await tester.pumpAndSettle();

    final halleluyahSwitch = find.byKey(const ValueKey('drawer-toggle-group_songs::הללויה'));
    final ashreiSwitch = find.byKey(const ValueKey('drawer-toggle-group_songs::אשרי'));
    expect(halleluyahSwitch, findsOneWidget);
    expect(ashreiSwitch, findsOneWidget);

    await tester.tap(halleluyahSwitch);
    await tester.pumpAndSettle();

    expect(harness.container.read(preferencesProvider).hiddenSections, contains('group_songs::הללויה'));
    expect(tester.widget<Switch>(halleluyahSwitch).value, isFalse);
    expect(tester.widget<Switch>(ashreiSwitch).value, isTrue);

    Navigator.of(tester.element(find.byType(SectionDrawer))).pop();
    await tester.pumpAndSettle();

    expect(find.text('טקסט אשרי'), findsOneWidget);
    expect(find.text('טקסט הללויה'), findsNothing);

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section-drawer-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('drawer-toggle-group_songs')));
    await tester.pumpAndSettle();

    expect(harness.container.read(preferencesProvider).hiddenSections, equals({'group_songs'}));

    await tester.tap(find.byKey(const ValueKey('drawer-edit-expand-group_songs')));
    await tester.pumpAndSettle();
    await tester.tap(ashreiSwitch);
    await tester.pumpAndSettle();

    expect(harness.container.read(preferencesProvider).hiddenSections, equals({'group_songs::הללויה'}));
  });

  testWidgets('AppBar shows live current section subtitle and updates on section jump', (tester) async {
    await pumpScreen(tester, tefilla: groupedFixture);

    final subtitle = find.byKey(const ValueKey('tefilla-current-section'));
    expect(subtitle, findsOneWidget);
    expect(tester.widget<Text>(subtitle).data, 'פסוקי דזמרה');

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section-expand-group_songs')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section-sub-group_songs::הללויה')));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(subtitle).data, 'פסוקי דזמרה · הללויה');

    await tester.tap(find.byIcon(Icons.toc));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(SectionDrawer), matching: find.text('שמע')));
    await tester.pumpAndSettle();

    expect(tester.widget<Text>(subtitle).data, 'שמע');
  });

  testWidgets('fast-scroll thumb stays hidden during normal reading scroll and appears on fast fling', (tester) async {
    final longTefilla = Tefilla(
      type: TefillaType.shacharit,
      nusach: Nusach.ashkenaz,
      sections: [
        for (var i = 0; i < 16; i++)
          TefillaSection(
            title: 'קטע $i',
            group: 'group_$i',
            groupTitle: 'חלק $i',
            paragraphs: [
              for (var p = 0; p < 5; p++)
                TefillaParagraph(he: 'טקסט ארוך לפסקה $p בתוך קטע $i של התפילה היומית'),
            ],
          ),
      ],
    );

    await pumpScreen(tester, tefilla: longTefilla);

    final thumbOpacity = find.byKey(const ValueKey('fast-scroll-thumb-opacity'));
    final bubbleOpacity = find.byKey(const ValueKey('fast-scroll-bubble-opacity'));
    expect(tester.widget<AnimatedOpacity>(thumbOpacity).opacity, 0);
    expect(tester.widget<AnimatedOpacity>(bubbleOpacity).opacity, 0);

    await tester.timedDrag(
      find.byType(SuperListView),
      const Offset(0, -180),
      const Duration(milliseconds: 600),
    );
    await tester.pump();
    expect(tester.widget<AnimatedOpacity>(thumbOpacity).opacity, 0);
    expect(tester.widget<AnimatedOpacity>(bubbleOpacity).opacity, 0);

    await tester.fling(find.byType(SuperListView), const Offset(0, -1400), 4000);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.widget<AnimatedOpacity>(thumbOpacity).opacity, 1);
    expect(tester.widget<AnimatedOpacity>(bubbleOpacity).opacity, 1);

    final track = find.byKey(const ValueKey('fast-scroll-track'));
    final trackRect = tester.getRect(track);
    final gesture = await tester.startGesture(Offset(trackRect.center.dx, trackRect.top + 30));
    await tester.pump();
    await gesture.moveTo(Offset(trackRect.center.dx, trackRect.bottom - 30));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('fast-scroll-bubble')), findsOneWidget);
    final subtitleText = tester.widget<Text>(find.byKey(const ValueKey('tefilla-current-section'))).data!;
    expect(subtitleText, isNot('חלק 0 · קטע 0'));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedOpacity>(thumbOpacity).opacity, 0);
    expect(tester.widget<AnimatedOpacity>(bubbleOpacity).opacity, 0);
  });
}
