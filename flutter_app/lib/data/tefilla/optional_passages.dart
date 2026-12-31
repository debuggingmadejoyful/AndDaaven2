import 'nusach.dart';
import 'tefilla_condition.dart';
import 'tefilla_type.dart';

class OptionalPassage {
  const OptionalPassage({
    required this.id,
    required this.tefilla,
    required this.title,
    required this.titleHe,
    required this.nusachim,
    this.condition,
  });

  final String id;
  final TefillaType tefilla;
  final String title;
  final String titleHe;
  final Set<Nusach> nusachim;
  final TefillaCondition? condition;

  bool appliesTo(Nusach nusach) => nusachim.contains(nusach);
}

const List<OptionalPassage> optionalPassages = [
  OptionalPassage(
    id: 'shacharit_prayer_before',
    tefilla: TefillaType.shacharit,
    title: 'Prayer before davening',
    titleHe: 'תפילה קודם התפילה',
    nusachim: {Nusach.sefard},
  ),
  OptionalPassage(
    id: 'shacharit_petichat_eliyahu',
    tefilla: TefillaType.shacharit,
    title: 'Petichat Eliyahu',
    titleHe: 'פתיחת אליהו',
    nusachim: {Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_tallit_tefillin',
    tefilla: TefillaType.shacharit,
    title: 'Tallit & Tefillin',
    titleHe: 'טלית ותפילין',
    nusachim: {Nusach.ashkenaz, Nusach.sefard, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_chana',
    tefilla: TefillaType.shacharit,
    title: 'Prayer of Chanah',
    titleHe: 'ותתפלל חנה',
    nusachim: {Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_adon_olam_yigdal',
    tefilla: TefillaType.shacharit,
    title: 'Ma Tovu, Adon Olam & Yigdal',
    titleHe: 'מה טובו, אדון עולם ויגדל',
    nusachim: {Nusach.ashkenaz, Nusach.sefard},
  ),
  OptionalPassage(
    id: 'shacharit_akeidah',
    tefilla: TefillaType.shacharit,
    title: 'Akeidah',
    titleHe: 'עקדה',
    nusachim: {Nusach.ashkenaz, Nusach.sefard, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_ol_malchut',
    tefilla: TefillaType.shacharit,
    title: 'Ol Malchut Shamayim',
    titleHe: 'עול מלכות שמים',
    nusachim: {Nusach.ashkenaz, Nusach.sefard, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_korbanot',
    tefilla: TefillaType.shacharit,
    title: 'Korbanot',
    titleHe: 'קרבנות',
    nusachim: {Nusach.ashkenaz, Nusach.sefard, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_shir_shel_yom',
    tefilla: TefillaType.shacharit,
    title: 'Song of the Day (Shir Shel Yom)',
    titleHe: 'שיר של יום',
    nusachim: {Nusach.ashkenaz, Nusach.sefard, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_ein_keloheinu_ketoret',
    tefilla: TefillaType.shacharit,
    title: "Ein K'Eloheinu & Pitum HaKetoret",
    titleHe: 'אין כאלוהינו ופטום הקטורת',
    nusachim: {Nusach.ashkenaz, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'shacharit_shesh_zechirot',
    tefilla: TefillaType.shacharit,
    title: 'Six Remembrances, Ten Commandments & 13 Principles',
    titleHe: 'שש זכירות, עשרת הדברות וי"ג עיקרים',
    nusachim: {Nusach.ashkenaz},
  ),
  OptionalPassage(
    id: 'mincha_korbanot',
    tefilla: TefillaType.mincha,
    title: 'Korbanot',
    titleHe: 'קרבנות',
    nusachim: {Nusach.sefard, Nusach.edotHamizrach},
  ),
  OptionalPassage(
    id: 'mincha_psalm_49',
    tefilla: TefillaType.mincha,
    title: 'Psalm 49 (House of Mourning)',
    titleHe: 'למנצח לבני קרח',
    nusachim: {Nusach.sefard},
  ),
  OptionalPassage(
    id: 'maariv_kiddush_levana',
    tefilla: TefillaType.maariv,
    title: 'Kiddush Levana',
    titleHe: 'ברכת הלבנה',
    nusachim: {Nusach.ashkenaz},
  ),
  OptionalPassage(
    id: 'maariv_bedtime_shema',
    tefilla: TefillaType.maariv,
    title: 'Bedtime Shema',
    titleHe: 'קריאת שמע על המיטה',
    nusachim: {Nusach.ashkenaz},
  ),
  OptionalPassage(
    id: 'berachot_state_of_israel',
    tefilla: TefillaType.berachot,
    title: 'State of Israel & IDF HaRachaman',
    titleHe: 'הרחמן למדינת ישראל וצה"ל',
    nusachim: {Nusach.ashkenaz, Nusach.sefard, Nusach.edotHamizrach},
    condition: TefillaCondition.stateOfIsrael,
  ),
];

const Map<String, String> _canonicalGroupLabels = {
  'shacharit_prayer_before': 'Shacharit · Prayer before davening',
  'shacharit_petichat_eliyahu': 'Shacharit · Petichat Eliyahu',
  'shacharit_modeh_ani': 'Shacharit · Modeh Ani',
  'shacharit_tallit_tefillin': 'Shacharit · Tallit & Tefillin',
  'shacharit_chana': 'Shacharit · Prayer of Chanah',
  'shacharit_adon_olam_yigdal': 'Shacharit · Ma Tovu, Adon Olam & Yigdal',
  'shacharit_birkot_hashachar': 'Shacharit · Birkot HaShachar',
  'shacharit_akeidah': 'Shacharit · Akeidah',
  'shacharit_ol_malchut': 'Shacharit · Ol Malchut Shamayim',
  'shacharit_korbanot': 'Shacharit · Korbanot',
  'shacharit_pesukei_dzimra': "Shacharit · Pesukei D'Zimra",
  'shacharit_shema': 'Shacharit · Shema & Its Blessings',
  'shacharit_amidah': 'Shacharit · Amidah',
  'shacharit_avinu_malkeinu': 'Shacharit · Avinu Malkeinu',
  'shacharit_tachanun': 'Shacharit · Tachanun',
  'shacharit_hallel': 'Shacharit · Hallel',
  'shacharit_torah_reading': 'Shacharit · Torah Reading',
  'shacharit_ashrei_uva_letzion': "Shacharit · Ashrei & Uva L'Tzion",
  'shacharit_musaf': 'Shacharit · Musaf',
  'shacharit_shir_shel_yom': 'Shacharit · Song of the Day (Shir Shel Yom)',
  'shacharit_ein_keloheinu_ketoret': "Shacharit · Ein K'Eloheinu & Pitum HaKetoret",
  'shacharit_aleinu': 'Shacharit · Aleinu',
  'shacharit_shesh_zechirot': 'Shacharit · Six Remembrances, Ten Commandments & 13 Principles',
  'mincha_korbanot': 'Mincha · Korbanot',
  'mincha_ashrei': 'Mincha · Ashrei',
  'mincha_fast_torah': 'Mincha · Torah Reading (Fast Day)',
  'mincha_amidah': 'Mincha · Amidah',
  'mincha_avinu_malkeinu': 'Mincha · Avinu Malkeinu',
  'mincha_tachanun': 'Mincha · Tachanun',
  'mincha_aleinu': 'Mincha · Aleinu',
  'mincha_psalm_49': 'Mincha · Psalm 49 (House of Mourning)',
  'maariv_shema': 'Maariv · Shema & Its Blessings',
  'maariv_amidah': 'Maariv · Amidah',
  'maariv_motzaei_shabbat': 'Maariv · Motzaei Shabbat',
  'maariv_omer': 'Maariv · Sefirat HaOmer',
  'maariv_aleinu': 'Maariv · Aleinu',
  'maariv_kiddush_levana': 'Maariv · Kiddush Levana',
  'maariv_bedtime_shema': 'Maariv · Bedtime Shema',
  'berachot_birkat_hamazon': "B'rachot · Birkat HaMazon",
  'berachot_state_of_israel': "B'rachot · State of Israel & IDF HaRachaman",
  'berachot_meein_shalosh': "B'rachot · Al HaMichya (Me'ein Shalosh)",
  'berachot_food': "B'rachot · Food & Drink",
  'berachot_fragrance': "B'rachot · Fragrances",
  'berachot_sights_sounds': "B'rachot · Sights & Wonders",
  'berachot_mitzvot': "B'rachot · Mitzvot & Occasions",
  'berachot_travel': "B'rachot · Tefillat HaDerech",
  'berachot_brit_milah': "B'rachot · Brit Milah",
};

String displayLabelForGroupId(String groupId) {
  final canonical = _canonicalGroupLabels[groupId];
  if (canonical != null) return canonical;
  final subIndex = groupId.indexOf('::');
  if (subIndex > 0 && subIndex + 2 < groupId.length) {
    final parentId = groupId.substring(0, subIndex);
    final subTitle = groupId.substring(subIndex + 2);
    final parentLabel = _canonicalGroupLabels[parentId];
    if (parentLabel != null) {
      final dotIndex = parentLabel.indexOf(' · ');
      final prefix = dotIndex > 0 ? parentLabel.substring(0, dotIndex) : parentLabel;
      return '$prefix · $subTitle';
    }
    return subTitle;
  }
  final colonIndex = groupId.indexOf(':');
  if (colonIndex != -1 && colonIndex + 1 < groupId.length) {
    return groupId.substring(colonIndex + 1);
  }
  return groupId;
}

List<OptionalPassage> optionalPassagesForNusach(Nusach nusach) => [
      for (final passage in optionalPassages)
        if (passage.appliesTo(nusach)) passage,
    ];

Set<String> curatedOptionalGroupIds(Nusach nusach) => Set.unmodifiable({
      for (final passage in optionalPassages)
        if (passage.appliesTo(nusach)) passage.id,
    });
