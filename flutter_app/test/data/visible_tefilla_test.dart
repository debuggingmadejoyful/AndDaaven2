import 'package:davening/data/calendar/civil_time.dart';
import 'package:davening/data/calendar/hebrew_calendar.dart';
import 'package:davening/data/calendar/kosher_support.dart';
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
  int? dayOfWeek,
}) =>
    LiturgyRuling(
      saidToday: {for (final condition in TefillaCondition.values) condition: said.contains(condition)},
      recentlySwitched: recentlySwitched,
      omerCount: omerCount,
      omerCountHebrew: omerCountHebrew,
      dayOfWeek: dayOfWeek,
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

  test('weekday and omerDay filter paragraphs only when ruling carries a value', () {
    const section = TefillaSection(
      title: 'שיר של יום',
      paragraphs: [
        TefillaParagraph(he: 'ראשון', weekday: 1),
        TefillaParagraph(he: 'שני', weekday: 2),
        TefillaParagraph(he: 'משותף'),
      ],
    );
    expect(texts(visibleSection(section, ruling(dayOfWeek: 2))!), ['שני', 'משותף']);
    expect(texts(visibleSection(section, ruling())!), ['ראשון', 'שני', 'משותף']);
    expect(texts(visibleSection(section, null)!), ['ראשון', 'שני', 'משותף']);

    const omerSection = TefillaSection(
      title: 'ספירת העומר',
      condition: TefillaCondition.omer,
      paragraphs: [
        TefillaParagraph(he: 'ברכה'),
        TefillaParagraph(he: 'יום א', omerDay: 1),
        TefillaParagraph(he: 'יום לג', omerDay: 33),
      ],
    );
    expect(
      texts(visibleSection(omerSection, ruling(said: {TefillaCondition.omer}, omerCount: 33))!),
      ['ברכה', 'יום לג'],
    );
    expect(texts(visibleSection(omerSection, null)!), ['ברכה', 'יום א', 'יום לג']);
  });

  group('bundled texts Phase 2 regression checks', () {
    late TefillaRepository assetsRepo;

    setUpAll(() {
      assetsRepo = TefillaRepository(bundle: DiskAssetBundle('assets'), basePath: 'texts');
    });

    CivilDate dateOf(int year, int month, int day) => gregorianDateOfHebrew(year, month, day);

    String plainHebrew(String text) => text
        .replaceAll('\u05BE', ' ')
        .replaceAll(RegExp(r'<[^>]*>|[\u0591-\u05C7]'), '');

    String allText(VisibleTefilla visible) =>
        visible.sections.expand((s) => s.paragraphs).map((p) => p.he).join('\n');

    String allWithInstructions(VisibleTefilla visible) => visible.sections
        .expand((s) => s.paragraphs)
        .expand((p) => [...p.instructionsBefore.map((i) => i.he), p.he, ...p.instructionsAfter.map((i) => i.he)])
        .join('\n');

    test('edot hamizrach yaaleh veyavo continuation hides on plain weekdays and shows on rosh chodesh', () async {
      final weekday = dateOf(5787, JewishDate.CHESHVAN, 11);
      final rc = dateOf(5786, JewishDate.IYAR, 1);
      for (final type in [TefillaType.shacharit, TefillaType.mincha, TefillaType.maariv, TefillaType.berachot]) {
        final t = await assetsRepo.load(type, Nusach.edotHamizrach);
        final hidden = buildVisibleTefilla(t, LiturgyEngine.evaluate(type, weekday, false, const LiturgySettings(), nusach: Nusach.edotHamizrach));
        final shown = buildVisibleTefilla(t, LiturgyEngine.evaluate(type, rc, false, const LiturgySettings(), nusach: Nusach.edotHamizrach));
        expect(allText(hidden), isNot(contains('לְרַחֵם בּוֹ')));
        expect(allText(shown), contains('לְרַחֵם בּוֹ'));
      }
    });

    test('ashkenaz musaf chanukah al hanissim hides on non-chanukah rosh chodesh and shows on chanukah', () async {
      final shacharit = await assetsRepo.load(TefillaType.shacharit, Nusach.ashkenaz);
      final rcIyar = buildVisibleTefilla(
        shacharit,
        LiturgyEngine.evaluate(TefillaType.shacharit, dateOf(5786, JewishDate.IYAR, 1), false, const LiturgySettings()),
      );
      final rcTevet = buildVisibleTefilla(
        shacharit,
        LiturgyEngine.evaluate(TefillaType.shacharit, dateOf(5786, JewishDate.TEVES, 1), false, const LiturgySettings()),
      );
      expect(allText(rcIyar), isNot(contains('וְאַתָּה בְּרַחֲמֶיךָ')));
      expect(allText(rcIyar), isNot(contains('וְאַחַר כֵּן בָּאוּ בָנֶיךָ')));
      expect(allText(rcTevet), contains('וְאַתָּה בְּרַחֲמֶיךָ'));
      expect(allText(rcTevet), contains('וְאַחַר כֵּן בָּאוּ בָנֶיךָ'));
    });

    test('nachem shows only on tisha beav mincha across all nusachim', () async {
      final tevet10 = dateOf(5786, JewishDate.TEVES, 10);
      final tishaBeav = dateOf(5786, JewishDate.AV, 9);
      for (final nusach in Nusach.values) {
        final mincha = await assetsRepo.load(TefillaType.mincha, nusach);
        final minorFast = buildVisibleTefilla(
          mincha,
          LiturgyEngine.evaluate(TefillaType.mincha, tevet10, false, const LiturgySettings(), nusach: nusach),
        );
        final av9 = buildVisibleTefilla(
          mincha,
          LiturgyEngine.evaluate(TefillaType.mincha, tishaBeav, false, const LiturgySettings(), nusach: nusach),
        );
        expect(allText(minorFast), isNot(contains('נַחֵם')));
        expect(allText(av9), contains('נַחֵם'));
      }
    });

    test('chol hamoed pesach and sukkot clauses do not cross-leak across all nusachim', () async {
      final pesach = dateOf(5786, JewishDate.NISSAN, 17);
      final sukkot = dateOf(5787, JewishDate.TISHREI, 17);
      for (final nusach in Nusach.values) {
        for (final type in [TefillaType.shacharit, TefillaType.mincha, TefillaType.maariv]) {
          final tefilla = await assetsRepo.load(type, nusach);
          final onPesach = buildVisibleTefilla(
            tefilla,
            LiturgyEngine.evaluate(type, pesach, false, const LiturgySettings(), nusach: nusach),
          );
          final onSukkot = buildVisibleTefilla(
            tefilla,
            LiturgyEngine.evaluate(type, sukkot, false, const LiturgySettings(), nusach: nusach),
          );
          final avodaPesach = onPesach.sections.firstWhere(
            (s) => s.title == 'עבודה',
            orElse: () => onPesach.sections.firstWhere((s) => s.title == 'עמידה'),
          );
          final avodaSukkot = onSukkot.sections.firstWhere(
            (s) => s.title == 'עבודה',
            orElse: () => onSukkot.sections.firstWhere((s) => s.title == 'עמידה'),
          );
          final pesachBody = plainHebrew(avodaPesach.paragraphs.map((p) => p.he).join('\n'));
          final sukkotBody = plainHebrew(avodaSukkot.paragraphs.map((p) => p.he).join('\n'));
          expect(pesachBody, contains('המצות'));
          expect(pesachBody, isNot(contains('הסכות')));
          expect(sukkotBody, contains('הסכות'));
          expect(sukkotBody, isNot(contains('המצות')));
        }
      }
    });

    test('edot hamizrach psalm 22 shows on purim/shushan purim and avinu malkenu katvenu only on AYT', () async {
      final shacharit = await assetsRepo.load(TefillaType.shacharit, Nusach.edotHamizrach);
      final mincha = await assetsRepo.load(TefillaType.mincha, Nusach.edotHamizrach);
      final taanitEsther = dateOf(5786, JewishDate.ADAR, 13);
      final purim = dateOf(5786, JewishDate.ADAR, 14);
      final shushan = dateOf(5786, JewishDate.ADAR, 15);
      final tevet10 = dateOf(5786, JewishDate.TEVES, 10);
      final ayt = dateOf(5787, JewishDate.TISHREI, 5);

      expect(
        allText(buildVisibleTefilla(shacharit, LiturgyEngine.evaluate(TefillaType.shacharit, taanitEsther, false, const LiturgySettings(), nusach: Nusach.edotHamizrach))),
        isNot(contains('אַיֶּ֥לֶת הַשַּׁ֗חַר')),
      );
      expect(
        allText(buildVisibleTefilla(shacharit, LiturgyEngine.evaluate(TefillaType.shacharit, purim, false, const LiturgySettings(), nusach: Nusach.edotHamizrach))),
        contains('אַיֶּ֥לֶת הַשַּׁ֗חַר'),
      );
      expect(
        allText(buildVisibleTefilla(shacharit, LiturgyEngine.evaluate(TefillaType.shacharit, shushan, true, const LiturgySettings(), nusach: Nusach.edotHamizrach, inJerusalem: true))),
        contains('אַיֶּ֥לֶת הַשַּׁ֗חַר'),
      );

      for (final tefilla in [shacharit, mincha]) {
        final onFast = buildVisibleTefilla(
          tefilla,
          LiturgyEngine.evaluate(tefilla.type, tevet10, false, const LiturgySettings(), nusach: Nusach.edotHamizrach),
        );
        final onAyt = buildVisibleTefilla(
          tefilla,
          LiturgyEngine.evaluate(tefilla.type, ayt, false, const LiturgySettings(), nusach: Nusach.edotHamizrach),
        );
        expect(allText(onFast), isNot(contains('כָּתְבֵנוּ בְּסֵפֶר חַיִּים')));
        expect(allText(onAyt), contains('כָּתְבֵנוּ בְּסֵפֶר חַיִּים'));
      }
    });

    test('motzaei shabbat and baruch hashem lolam filter accurately across nusachim', () async {
      var sunday = dateOf(5787, JewishDate.CHESHVAN, 11);
      while (jewishCalendarFor(sunday).getDayOfWeek() != JewishDate.sunday) {
        sunday = sunday.plusDays(1);
      }
      final tuesday = sunday.plusDays(2);

      for (final nusach in Nusach.values) {
        final maariv = await assetsRepo.load(TefillaType.maariv, nusach);
        final motzaei = buildVisibleTefilla(
          maariv,
          LiturgyEngine.evaluate(TefillaType.maariv, sunday, false, const LiturgySettings(), nusach: nusach),
        );
        final weeknight = buildVisibleTefilla(
          maariv,
          LiturgyEngine.evaluate(TefillaType.maariv, tuesday, false, const LiturgySettings(), nusach: nusach),
        );
        expect(allText(motzaei), contains('חוֹנַנְתָּ'));
        expect(allText(weeknight), isNot(contains('חוֹנַנְתָּ')));
      }

      final ashkMaariv = await assetsRepo.load(TefillaType.maariv, Nusach.ashkenaz);
      final diaspora = buildVisibleTefilla(
        ashkMaariv,
        LiturgyEngine.evaluate(TefillaType.maariv, tuesday, false, const LiturgySettings()),
      );
      final israel = buildVisibleTefilla(
        ashkMaariv,
        LiturgyEngine.evaluate(TefillaType.maariv, tuesday, true, const LiturgySettings()),
      );
      expect(sectionTitled(diaspora, 'ברוך ה׳ לעולם'), isNotNull);
      expect(sectionTitled(israel, 'ברוך ה׳ לעולם'), isNull);
    });

    test('birkat hamazon shabbat and yom tov clauses hide on rosh chodesh weekday across all nusachim', () async {
      final rcSivan = dateOf(5786, JewishDate.SIVAN, 1);
      final shavuot = dateOf(5786, JewishDate.SIVAN, 6);
      var shabbat = dateOf(5787, JewishDate.CHESHVAN, 11);
      while (jewishCalendarFor(shabbat).getDayOfWeek() != JewishDate.saturday) {
        shabbat = shabbat.plusDays(1);
      }

      for (final nusach in Nusach.values) {
        final berachot = await assetsRepo.load(TefillaType.berachot, nusach);
        expect(berachot.sections.first.title, 'ברכת המזון');

        final onRc = buildVisibleTefilla(
          berachot,
          LiturgyEngine.evaluate(TefillaType.berachot, rcSivan, false, const LiturgySettings(), nusach: nusach),
        );
        final onShabbat = buildVisibleTefilla(
          berachot,
          LiturgyEngine.evaluate(TefillaType.berachot, shabbat, false, const LiturgySettings(), nusach: nusach),
        );
        final onShavuot = buildVisibleTefilla(
          berachot,
          LiturgyEngine.evaluate(TefillaType.berachot, shavuot, false, const LiturgySettings(), nusach: nusach),
        );
        final rcPlain = plainHebrew(allText(onRc));
        final shabbatPlain = plainHebrew(allText(onShabbat));
        final shavuotPlain = plainHebrew(allText(onShavuot));
        expect(rcPlain, isNot(contains('והחליצנו')));
        expect(rcPlain, isNot(contains('הזכרון הזה')));
        expect(rcPlain, isNot(contains('עצרת')));
        if (nusach == Nusach.ashkenaz) {
          expect(rcPlain, isNot(contains('מקרא קדש')));
        }
        expect(shabbatPlain, contains('והחליצנו'));
        expect(shavuotPlain, contains('הזכרון הזה'));
      }
    });

    test('half hallel hides lo lanu and ahavti while full hallel shows them across all nusachim', () async {
      final rcIyar = dateOf(5786, JewishDate.IYAR, 1);
      final chanuka = dateOf(5786, JewishDate.KISLEV, 26);
      for (final nusach in Nusach.values) {
        final shacharit = await assetsRepo.load(TefillaType.shacharit, nusach);
        final half = buildVisibleTefilla(
          shacharit,
          LiturgyEngine.evaluate(TefillaType.shacharit, rcIyar, false, const LiturgySettings(), nusach: nusach),
        );
        final full = buildVisibleTefilla(
          shacharit,
          LiturgyEngine.evaluate(TefillaType.shacharit, chanuka, false, const LiturgySettings(), nusach: nusach),
        );
        final halfHallel = plainHebrew(
          half.sections
              .where((s) => s.title.contains('הלל'))
              .expand((s) => s.paragraphs)
              .map((p) => p.he)
              .join('\n'),
        );
        final fullHallel = plainHebrew(
          full.sections
              .where((s) => s.title.contains('הלל'))
              .expand((s) => s.paragraphs)
              .map((p) => p.he)
              .join('\n'),
        );
        expect(halfHallel, contains('בצאת'));
        expect(halfHallel, isNot(contains('לא לנו')));
        expect(halfHallel, isNot(contains('אהבתי')));
        expect(fullHallel, contains('לא לנו'));
        expect(fullHallel, contains('אהבתי'));
      }
    });

    test('mizmor letoda, lamnatzeach, and shir shel yom filter accurately across all nusachim', () async {
      final erevPesach = dateOf(5786, JewishDate.NISSAN, 14);
      final rcIyar = dateOf(5786, JewishDate.IYAR, 1);
      var tuesday = dateOf(5787, JewishDate.CHESHVAN, 11);
      while (jewishCalendarFor(tuesday).getDayOfWeek() != JewishDate.tuesday) {
        tuesday = tuesday.plusDays(1);
      }

      for (final nusach in Nusach.values) {
        final shacharit = await assetsRepo.load(TefillaType.shacharit, nusach);
        final onErevPesach = buildVisibleTefilla(
          shacharit,
          LiturgyEngine.evaluate(TefillaType.shacharit, erevPesach, false, const LiturgySettings(), nusach: nusach),
        );
        final onRc = buildVisibleTefilla(
          shacharit,
          LiturgyEngine.evaluate(TefillaType.shacharit, rcIyar, false, const LiturgySettings(), nusach: nusach),
        );
        final onTuesday = buildVisibleTefilla(
          shacharit,
          LiturgyEngine.evaluate(TefillaType.shacharit, tuesday, false, const LiturgySettings(), nusach: nusach),
        );
        expect(plainHebrew(allText(onErevPesach)), isNot(contains('הריעו ל')));
        expect(plainHebrew(allText(onTuesday)), contains('הריעו ל'));
        expect(plainHebrew(allText(onRc)), isNot(contains('יענך')));
        final shir = plainHebrew(sectionTitled(onTuesday, 'שיר של יום')!.paragraphs.map((p) => p.he).join('\n'));
        expect(shir, contains('עד מתי תשפטו עול'));
        expect(shir, isNot(contains('לה הארץ ומלואה')));
      }
    });

    test('sefirat haomer shows only today count alongside shared prayers across all nusachim', () async {
      final lagBaomer = dateOf(5786, JewishDate.IYAR, 18);
      for (final nusach in Nusach.values) {
        final maariv = await assetsRepo.load(TefillaType.maariv, nusach);
        final visible = buildVisibleTefilla(
          maariv,
          LiturgyEngine.evaluate(TefillaType.maariv, lagBaomer, false, const LiturgySettings(), nusach: nusach),
        );
        final omer = sectionTitled(visible, 'ספירת העומר')!;
        final text = plainHebrew(texts(omer).join('\n'));
        final withInstr = plainHebrew(allWithInstructions(VisibleTefilla(tefilla: maariv, ruling: visible.ruling, sections: [omer])));
        expect(omer.omerCount, 33);
        expect(text, contains('ברוך אתה'));
        expect(text, contains('הרחמן'));
        expect(text, contains('שלשה ושלשים'));
        expect(text, isNot(contains('יום אחד')));
        expect(text, isNot(contains('תשעה וארבעים')));
        expect(withInstr, contains('י"ח אייר'));
        expect(withInstr, isNot(contains('ט"ז ניסן')));
      }
    });
  });
}
