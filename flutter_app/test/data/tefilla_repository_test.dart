import 'package:davening/data/tefilla/nusach.dart';
import 'package:davening/data/tefilla/tefilla.dart';
import 'package:davening/data/tefilla/tefilla_condition.dart';
import 'package:davening/data/tefilla/tefilla_repository.dart';
import 'package:davening/data/tefilla/tefilla_type.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/disk_asset_bundle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DiskAssetBundle bundle;
  late TefillaRepository repository;

  setUp(() {
    bundle = DiskAssetBundle('test/fixtures');
    repository = TefillaRepository(bundle: bundle, basePath: 'texts');
  });

  test('index maps known nusachim and tefilla types and skips unknown ones', () async {
    final index = await repository.index();
    expect(index.entries.keys, unorderedEquals([Nusach.ashkenaz, Nusach.sefard]));
    expect(index.pathFor(Nusach.ashkenaz, TefillaType.shacharit), 'ashkenaz/shacharit.json');
    expect(index.pathFor(Nusach.sefard, TefillaType.kiddushLevana), 'common/kiddush_levana.json');
    expect(index.pathFor(Nusach.edotHamizrach, TefillaType.shacharit), isNull);
    expect(index.typesFor(Nusach.ashkenaz), [TefillaType.shacharit, TefillaType.mincha, TefillaType.kiddushLevana]);
  });

  test('tefilla file parses sections, paragraphs, conditions and instructions', () async {
    final tefilla = await repository.load(TefillaType.shacharit, Nusach.ashkenaz);
    expect(tefilla.type, TefillaType.shacharit);
    expect(tefilla.nusach, Nusach.ashkenaz);
    expect(tefilla.name, 'Shacharit');
    expect(tefilla.source, 'Sefaria · Siddur Ashkenaz · Test Version');
    expect(tefilla.translationSource, 'Test Translation (CC0)');
    expect(tefilla.sourceDescription, 'Sefaria · Siddur Ashkenaz · Test Version · Test Translation (CC0)');
    expect(tefilla.hasTranslation, isTrue);
    expect(tefilla.sections.map((section) => section.title), [
      'ברכות השחר',
      'שמונה עשרה',
      'תחנון',
      'הלל',
      'ספירת העומר',
      'הוראות',
    ]);

    final morning = tefilla.sections.first;
    expect(morning.titleEn, 'Morning Blessings');
    expect(morning.condition, isNull);
    expect(morning.paragraphs.first.instruction, isTrue);
    expect(morning.paragraphs[1].he, 'ברוך אתה');
    expect(morning.paragraphs[1].en, 'Blessed are You');
    expect(morning.paragraphs[2].en, isNull);
    expect(morning.paragraphs[2].instruction, isFalse);

    final amidah = tefilla.sections[1];
    expect(amidah.paragraphs[1].condition, TefillaCondition.mashivHaruach);
    expect(amidah.paragraphs.last.condition, isNull);

    final tachanun = tefilla.sections[2];
    expect(tachanun.condition, TefillaCondition.tachanun);
    expect(tachanun.effectiveCondition(tachanun.paragraphs[0]), TefillaCondition.vehuRachum);
    expect(tachanun.effectiveCondition(tachanun.paragraphs[1]), TefillaCondition.tachanun);
  });

  test('a shared common file loads for each nusach that points at it', () async {
    final ashkenaz = await repository.load(TefillaType.kiddushLevana, Nusach.ashkenaz);
    final sefard = await repository.load(TefillaType.kiddushLevana, Nusach.sefard);
    expect(ashkenaz.nusach, Nusach.ashkenaz);
    expect(sefard.nusach, Nusach.sefard);
    expect(sefard.sections.single.paragraphs.single.en, 'Halleluyah');
  });

  test('loads are cached per nusach and type', () async {
    final first = repository.load(TefillaType.shacharit, Nusach.ashkenaz);
    final second = repository.load(TefillaType.shacharit, Nusach.ashkenaz);
    expect(identical(first, second), isTrue);
    await first;
    await repository.load(TefillaType.shacharit, Nusach.ashkenaz);
    expect(bundle.loadedKeys.where((key) => key == 'texts/ashkenaz/shacharit.json'), hasLength(1));
    expect(bundle.loadedKeys.where((key) => key == 'texts/index.json'), hasLength(1));

    repository.clearCache();
    await repository.load(TefillaType.shacharit, Nusach.ashkenaz);
    expect(bundle.loadedKeys.where((key) => key == 'texts/ashkenaz/shacharit.json'), hasLength(2));
  });

  test('a tefilla the nusach does not map fails with TefillaLoadException and is not cached', () async {
    await expectLater(
      repository.load(TefillaType.esther, Nusach.ashkenaz),
      throwsA(isA<TefillaLoadException>()),
    );
    await expectLater(
      repository.load(TefillaType.esther, Nusach.ashkenaz),
      throwsA(isA<TefillaLoadException>()),
    );
  });

  test('a missing index fails with TefillaLoadException', () async {
    final missing = TefillaRepository(bundle: bundle, basePath: 'no_such_dir');
    await expectLater(missing.index(), throwsA(isA<TefillaLoadException>()));
  });

  test('large files are parsed off the calling isolate with the same result', () async {
    final background = TefillaRepository(bundle: bundle, basePath: 'texts', backgroundParseThreshold: 0);
    final inline = await repository.load(TefillaType.shacharit, Nusach.ashkenaz);
    final parsed = await background.load(TefillaType.shacharit, Nusach.ashkenaz);
    expect(parsed.sections.length, inline.sections.length);
    expect(parsed.sections[1].paragraphs[4].condition, TefillaCondition.yaalehVeyavo);
  });

  test('bundled assets map verified texts across all nusachim', () async {
    final assetsRepo = TefillaRepository(bundle: DiskAssetBundle('assets'), basePath: 'texts');
    final index = await assetsRepo.index();
    for (final nusach in Nusach.values) {
      expect(index.typesFor(nusach), TefillaType.values);
    }
    expect(index.pathFor(Nusach.ashkenaz, TefillaType.kiddushLevana), 'ashkenaz/kiddush_levana.json');
    expect(index.pathFor(Nusach.sefard, TefillaType.kiddushLevana), 'ashkenaz/kiddush_levana.json');
    expect(index.pathFor(Nusach.edotHamizrach, TefillaType.kiddushLevana), 'edot_hamizrach/kiddush_levana.json');

    final shacharit = await assetsRepo.load(TefillaType.shacharit, Nusach.ashkenaz);
    final tenCommandments = shacharit.sections.firstWhere((s) => s.title == 'עשרת הדברות');
    expect(tenCommandments.paragraphs.first.en, contains('I am the LORD thy God'));
    expect(shacharit.source, contains('Tanach with Nikkud'));
    expect(shacharit.sections.any((s) => s.title == 'וידוי וי"ג מידות'), isFalse);
    final shirShelYom = shacharit.sections.firstWhere((s) => s.title == 'שיר של יום');
    expect(shirShelYom.paragraphs[1].weekday, 1);

    final ashMincha = await assetsRepo.load(TefillaType.mincha, Nusach.ashkenaz);
    expect(ashMincha.sections.any((s) => s.title == 'וידוי וי"ג מידות'), isFalse);

    final ashMaariv = await assetsRepo.load(TefillaType.maariv, Nusach.ashkenaz);
    expect(ashMaariv.source, isNot(contains('Siddur Veshinantam')));
    expect(ashMaariv.sections.any((s) => s.title == 'ויתן לך'), isFalse);
    final baruchHashem = ashMaariv.sections.firstWhere((s) => s.title == 'ברוך ה׳ לעולם');
    expect(baruchHashem.condition, TefillaCondition.diasporaOnly);
    final ashOmer = ashMaariv.sections.firstWhere((s) => s.title == 'ספירת העומר');
    expect(ashOmer.paragraphs[6].omerDay, 1);

    final sefBerachot = await assetsRepo.load(TefillaType.berachot, Nusach.sefard);
    expect(sefBerachot.sections.first.title, 'ברכת המזון');
    expect(sefBerachot.sections.first.paragraphs[2].he, contains('תְּהִלַּת יְהֹוָה'));

    final ashBerachot = await assetsRepo.load(TefillaType.berachot, Nusach.ashkenaz);
    expect(ashBerachot.sections.first.paragraphs[4].he, contains('תְּהִלַּת יְהֹוָה'));

    final compassExpectations = <(Nusach, TefillaType, List<String>)>[
      (Nusach.ashkenaz, TefillaType.shacharit, ['אבות', 'מוסף לראש חודש: אבות']),
      (Nusach.ashkenaz, TefillaType.mincha, ['אבות']),
      (Nusach.ashkenaz, TefillaType.maariv, ['אבות']),
      (Nusach.sefard, TefillaType.shacharit, ['עמידה', 'מוסף לראש חודש']),
      (Nusach.sefard, TefillaType.mincha, ['עמידה']),
      (Nusach.sefard, TefillaType.maariv, ['עמידה']),
      (Nusach.edotHamizrach, TefillaType.shacharit, ['עמידה', 'מוסף']),
      (Nusach.edotHamizrach, TefillaType.mincha, ['עמידה']),
      (Nusach.edotHamizrach, TefillaType.maariv, ['עמידה']),
    ];
    for (final (nusach, type, titles) in compassExpectations) {
      final loaded = await assetsRepo.load(type, nusach);
      final flagged = loaded.sections.where((s) => s.compass).map((s) => s.title).toList();
      expect(flagged, titles, reason: '$nusach $type compass sections');
    }

    final edotMaariv = await assetsRepo.load(TefillaType.maariv, Nusach.edotHamizrach);
    final omer = edotMaariv.sections.last;
    expect(omer.title, 'ספירת העומר');
    expect(omer.condition, TefillaCondition.omer);
    expect(omer.paragraphs, isNotEmpty);
    expect(omer.paragraphs[4].omerDay, 1);

    final esther = await assetsRepo.load(TefillaType.esther, Nusach.ashkenaz);
    expect(esther.sections, hasLength(10));
    expect(esther.sections.first.title, 'פרק א');
    expect(esther.sections.last.title, 'פרק י');
    expect(esther.sections.first.paragraphs.first.en, contains('Ahasuerus'));
  });

  test('TefillaParagraph parses optional shortHe and shortEn and ignores empty strings', () {
    final full = TefillaParagraph.fromJson({
      'he': 'הוראה ארוכה מאוד',
      'en': 'Very long instruction text',
      'shortHe': 'הוראה קצרה',
      'shortEn': 'Short note',
      'instruction': true,
    });
    expect(full.shortHe, 'הוראה קצרה');
    expect(full.shortEn, 'Short note');

    final empty = TefillaParagraph.fromJson({
      'he': 'הוראה',
      'en': 'Note',
      'shortHe': '',
      'shortEn': '',
      'instruction': true,
    });
    expect(empty.shortHe, isNull);
    expect(empty.shortEn, isNull);
    expect(empty.hidden, isFalse);
    expect(empty.heading, isFalse);

    final hidden = TefillaParagraph.fromJson({
      'he': 'הערה מוסתרת',
      'instruction': true,
      'hidden': true,
    });
    expect(hidden.instruction, isTrue);
    expect(hidden.hidden, isTrue);
    expect(hidden.heading, isFalse);

    final heading = TefillaParagraph.fromJson({
      'he': 'זכירת יציאת מצרים',
      'en': 'The Exodus',
      'heading': true,
    });
    expect(heading.heading, isTrue);
    expect(heading.instruction, isFalse);
    expect(heading.hidden, isFalse);
  });
}
