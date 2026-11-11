import 'package:davening/data/liturgy/liturgy_engine.dart';
import 'package:davening/data/liturgy/visible_tefilla.dart';
import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/disk_asset_bundle.dart';

LiturgyRuling ruling({
  Set<TefillaCondition> said = const {},
  Set<TefillaCondition> recentlySwitched = const {},
  int? omerCount,
  String? omerCountHebrew,
}) =>
    LiturgyRuling(
      saidToday: {for (final condition in TefillaCondition.values) condition: said.contains(condition)},
      recentlySwitched: recentlySwitched,
      omerCount: omerCount,
      omerCountHebrew: omerCountHebrew,
    );

List<String> texts(VisibleSection section) => [for (final paragraph in section.paragraphs) paragraph.he];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Tefilla shacharit;

  setUpAll(() async {
    final repository = TefillaRepository(bundle: DiskAssetBundle('test/fixtures'), basePath: 'texts');
    shacharit = await repository.load(TefillaType.shacharit, Nusach.ashkenaz);
  });

  VisibleSection? sectionTitled(VisibleTefilla visible, String title) {
    for (final section in visible.sections) {
      if (section.title == title) return section;
    }
    return null;
  }

  test('paragraphs whose condition is not said today are hidden', () {
    final visible = buildVisibleTefilla(shacharit, ruling(said: {TefillaCondition.moridHatal, TefillaCondition.vtenBracha}));
    expect(texts(sectionTitled(visible, 'שמונה עשרה')!), [
      'אתה גבור',
      'מוריד הטל',
      'ותן ברכה',
      '<b>מודים</b> אנחנו לך <small>כורע</small> שאתה',
      'על הניסים',
    ]);
  });

  test('sections whose condition is not said today disappear entirely', () {
    final visible = buildVisibleTefilla(shacharit, ruling());
    expect(sectionTitled(visible, 'תחנון'), isNull);
    expect(sectionTitled(visible, 'הלל'), isNull);
    expect(sectionTitled(visible, 'ספירת העומר'), isNull);

    final withTachanun = buildVisibleTefilla(shacharit, ruling(said: {TefillaCondition.tachanun}));
    expect(texts(sectionTitled(withTachanun, 'תחנון')!), ['ויאמר דוד']);
  });

  test('a section whose every paragraph is hidden disappears', () {
    const section = TefillaSection(
      title: 'יעלה ויבוא',
      paragraphs: [TefillaParagraph(he: 'יעלה ויבוא', condition: TefillaCondition.yaalehVeyavo)],
    );
    expect(visibleSection(section, ruling()), isNull);
  });

  test('instructions attach to the next paragraph, or the previous when last', () {
    final visible = buildVisibleTefilla(shacharit, ruling(said: {TefillaCondition.yaalehVeyavo}));
    final morning = sectionTitled(visible, 'ברכות השחר')!;
    expect(texts(morning), ['ברוך אתה', 'אלהי נשמה']);
    expect(morning.paragraphs.first.instructionsBefore.single.he, '<small>אומרים בעמידה</small>');
    expect(morning.paragraphs.first.hasInstructions, isTrue);
    expect(morning.paragraphs.last.hasInstructions, isFalse);

    final amidah = sectionTitled(visible, 'שמונה עשרה')!;
    final yaaleh = amidah.paragraphs.firstWhere((paragraph) => paragraph.he == 'יעלה ויבוא');
    expect(yaaleh.instructionsBefore.single.he, '<small>בראש חודש:</small>');
    expect(amidah.paragraphs.last.he, 'על הניסים');
    expect(amidah.paragraphs.last.instructionsBefore.single.he, '<small>בסוף התפילה</small>');
    expect(amidah.paragraphs.every((paragraph) => !paragraph.paragraph.instruction), isTrue);
  });

  test('a trailing instruction attaches to the previous paragraph', () {
    const section = TefillaSection(
      title: 'קדיש',
      paragraphs: [
        TefillaParagraph(he: 'יתגדל'),
        TefillaParagraph(he: 'ויתקדש'),
        TefillaParagraph(he: 'פוסע שלש פסיעות', instruction: true),
      ],
    );
    final visible = visibleSection(section, null)!;
    expect(texts(visible), ['יתגדל', 'ויתקדש']);
    expect(visible.paragraphs.last.instructionsAfter.single.he, 'פוסע שלש פסיעות');
    expect(visible.paragraphs.first.hasAttachedInstructions, isFalse);
  });

  test('an instruction for a hidden insertion is hidden with it', () {
    final visible = buildVisibleTefilla(shacharit, ruling());
    final amidah = sectionTitled(visible, 'שמונה עשרה')!;
    final allInstructions = [
      for (final paragraph in amidah.paragraphs) ...paragraph.instructionsBefore,
      for (final paragraph in amidah.paragraphs) ...paragraph.instructionsAfter,
    ];
    expect(allInstructions.map((instruction) => instruction.he), ['<small>בסוף התפילה</small>']);
  });

  test('a section holding only instructions keeps them as orphans and has no text', () {
    final visible = buildVisibleTefilla(shacharit, null);
    final instructionsOnly = sectionTitled(visible, 'הוראות')!;
    expect(instructionsOnly.hasText, isFalse);
    expect(instructionsOnly.orphanInstructions.single.he, '<small>אין כאן תפילה</small>');
    expect(visible.sectionsWithText().map((section) => section.title), isNot(contains('הוראות')));
  });

  test('with smart insertions off every section and paragraph is shown plainly', () {
    final visible = buildVisibleTefilla(shacharit, null);
    expect(visible.smartInsertionsApplied, isFalse);
    expect(visible.sections.map((section) => section.title), shacharit.sections.map((section) => section.title));
    for (var i = 0; i < shacharit.sections.length; i++) {
      final source = shacharit.sections[i].paragraphs.where((paragraph) => !paragraph.instruction).length;
      expect(visible.sections[i].paragraphs, hasLength(source));
    }
    expect(visible.sections.expand((section) => section.paragraphs).any((paragraph) => paragraph.bold), isFalse);
    expect(visible.sections.any((section) => section.showsOmerBanner), isFalse);
  });

  test('recently switched rain texts are bold, nothing else is', () {
    final visible = buildVisibleTefilla(
      shacharit,
      ruling(
        said: {TefillaCondition.mashivHaruach, TefillaCondition.vtenBracha},
        recentlySwitched: {TefillaCondition.mashivHaruach, TefillaCondition.moridHatal},
      ),
    );
    final amidah = sectionTitled(visible, 'שמונה עשרה')!;
    expect([for (final paragraph in amidah.paragraphs) if (paragraph.bold) paragraph.he], ['משיב הרוח ומוריד הגשם']);
  });

  test('the Omer section carries the count for its banner', () {
    final visible = buildVisibleTefilla(
      shacharit,
      ruling(said: {TefillaCondition.omer}, omerCount: 33, omerCountHebrew: 'ל״ג בעומר'),
    );
    final omer = sectionTitled(visible, 'ספירת העומר')!;
    expect(omer.showsOmerBanner, isTrue);
    expect(omer.omerCount, 33);
    expect(omer.omerCountHebrew, 'ל״ג בעומר');
    expect(sectionTitled(visible, 'שמונה עשרה')!.showsOmerBanner, isFalse);
  });

  test('inline small instructions can be stripped from paragraph text', () {
    final visible = buildVisibleTefilla(shacharit, null);
    final modim = sectionTitled(visible, 'שמונה עשרה')!
        .paragraphs
        .firstWhere((paragraph) => paragraph.he.contains('מודים'));
    expect(modim.hasInlineInstructions, isTrue);
    expect(modim.hasInstructions, isTrue);
    expect(modim.heWithoutInstructions, '<b>מודים</b> אנחנו לך שאתה');
    expect(removeInlineInstructions('<SMALL>bow</SMALL> here'), 'here');
  });
}
