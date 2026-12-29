import '../calendar/civil_time.dart';
import '../calendar/hebrew_calendar.dart';
import '../calendar/jewish_date_provider.dart';
import '../calendar/kosher_support.dart';
import '../tefilla/nusach.dart';
import '../tefilla/tefilla_condition.dart';
import '../tefilla/tefilla_type.dart';
import 'tefila_rules.dart';

enum RainOverride {
  auto('AUTO', 'Automatic'),
  winter('WINTER', "Force winter (Mashiv HaRuach / Tal U'Matar)"),
  summer('SUMMER', "Force summer (Morid HaTal / V'Ten Bracha)");

  const RainOverride(this.key, this.displayName);

  final String key;
  final String displayName;

  static RainOverride fromKey(String? key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    return RainOverride.auto;
  }
}

enum ConditionOverride {
  auto('AUTO', 'Automatic'),
  show('SHOW', 'Always said'),
  hide('HIDE', 'Never said');

  const ConditionOverride(this.key, this.displayName);

  final String key;
  final String displayName;

  static ConditionOverride? fromKey(String? key) {
    for (final value in values) {
      if (value.key == key) return value;
    }
    return null;
  }
}

class LiturgySettings {
  const LiturgySettings({
    this.enabled = true,
    this.rainOverride = RainOverride.auto,
    this.conditionOverrides = const {},
  });

  final bool enabled;
  final RainOverride rainOverride;
  final Map<TefillaCondition, ConditionOverride> conditionOverrides;

  ConditionOverride overrideFor(TefillaCondition condition) =>
      conditionOverrides[condition] ?? ConditionOverride.auto;

  @override
  bool operator ==(Object other) {
    if (other is! LiturgySettings ||
        other.enabled != enabled ||
        other.rainOverride != rainOverride) {
      return false;
    }
    for (final condition in TefillaCondition.values) {
      if (other.overrideFor(condition) != overrideFor(condition)) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
        enabled,
        rainOverride,
        Object.hashAll(TefillaCondition.values.map(overrideFor)),
      );
}

class LiturgyRuling {
  const LiturgyRuling({
    required this.saidToday,
    required this.recentlySwitched,
    required this.omerCount,
    required this.omerCountHebrew,
    this.dayOfWeek,
  });

  final Map<TefillaCondition, bool> saidToday;
  final Set<TefillaCondition> recentlySwitched;
  final int? omerCount;
  final String? omerCountHebrew;
  final int? dayOfWeek;

  bool isSaid(TefillaCondition condition) => saidToday[condition] ?? true;
}

abstract final class LiturgyEngine {
  static const int recentSwitchWindowDays = 30;

  static LiturgyRuling? evaluateDay(
    TefillaType type,
    LiturgicalDay day,
    LiturgySettings settings, {
    Nusach nusach = Nusach.ashkenaz,
    bool? inJerusalem,
  }) =>
      evaluate(
        type,
        day.gregorianDate,
        day.inIsrael,
        settings,
        nusach: nusach,
        inJerusalem: inJerusalem ?? (day.inIsrael && isJerusalemLocation(day.location)),
        isNight: day.isNight,
      );

  static LiturgyRuling? evaluate(
    TefillaType type,
    CivilDate date,
    bool inIsrael,
    LiturgySettings settings, {
    Nusach nusach = Nusach.ashkenaz,
    bool inJerusalem = false,
    bool isNight = false,
  }) {
    if (!settings.enabled) return null;
    final rules = LiturgyRules();
    final jc = jewishCalendarFor(date, inIsrael: inIsrael);

    final tachanunShacharis = rules.isTachanunRecitedShacharis(jc);
    final tachanun = switch (type) {
      TefillaType.mincha => rules.isTachanunRecitedMincha(jc),
      TefillaType.maariv => false,
      _ => tachanunShacharis,
    };
    final dayOfWeek = jc.getDayOfWeek();
    final jewishMonth = jc.getJewishMonth();
    final jewishDay = jc.getJewishDayOfMonth();
    final yomTovIndex = jc.getYomTovIndex();
    final isErevYomKippur = jewishMonth == JewishDate.TISHREI && jewishDay == 9;
    final aseresYemeiTeshuva = jewishMonth == JewishDate.TISHREI && jewishDay <= 10;
    final isTishaBeav = yomTovIndex == JewishCalendar.TISHA_BEAV;
    final fastDay =
        type == TefillaType.maariv ? isTishaBeav : (jc.isTaanis() && yomTovIndex != JewishCalendar.YOM_KIPPUR);
    final avinuMalkenuExcluded = dayOfWeek == JewishDate.saturday ||
        isErevYomKippur ||
        (dayOfWeek == JewishDate.friday && type == TefillaType.mincha);
    final avinuMalkenu =
        !avinuMalkenuExcluded && (aseresYemeiTeshuva || (fastDay && !isTishaBeav));

    final bool mashivHaruach;
    final bool moridHatal;
    if (jewishMonth == JewishDate.TISHREI && jewishDay == 22) {
      mashivHaruach = type == TefillaType.mincha || type == TefillaType.maariv;
      moridHatal = !mashivHaruach && nusach != Nusach.ashkenaz;
    } else if (jewishMonth == JewishDate.NISSAN && jewishDay == 15) {
      mashivHaruach = type == TefillaType.shacharit || type == TefillaType.maariv;
      moridHatal = !mashivHaruach && nusach != Nusach.ashkenaz;
    } else {
      mashivHaruach = rules.isMashivHaruachRecited(jc);
      moridHatal = nusach != Nusach.ashkenaz && rules.isMoridHatalRecited(jc);
    }

    final purimToday = inJerusalem ? yomTovIndex == JewishCalendar.SHUSHAN_PURIM : jc.isPurim();
    final dayOfOmer = jc.getDayOfOmer();
    final inOmer = dayOfOmer >= 1 && dayOfOmer <= 49;
    final migdol = dayOfWeek == JewishDate.saturday ||
        jc.isYomTovAssurBemelacha() ||
        jc.isCholHamoed() ||
        jc.isRoshChodesh() ||
        (dayOfWeek == JewishDate.sunday && isNight);
    final torahReading = dayOfWeek == JewishDate.monday ||
        dayOfWeek == JewishDate.thursday ||
        dayOfWeek == JewishDate.saturday ||
        jc.isRoshChodesh() ||
        jc.isYomTovAssurBemelacha() ||
        jc.isCholHamoed() ||
        jc.isChanukah() ||
        purimToday ||
        fastDay;

    final said = <TefillaCondition, bool>{
      TefillaCondition.yaalehVeyavo: rules.isYaalehVeyavoRecited(jc),
      TefillaCondition.alHanissim: purimToday || jc.isChanukah(),
      TefillaCondition.alHanissimChanuka: jc.isChanukah(),
      TefillaCondition.alHanissimPurim: purimToday,
      TefillaCondition.mashivHaruach: mashivHaruach,
      TefillaCondition.moridHatal: moridHatal,
      TefillaCondition.vtenTalUmatar: rules.isVeseinTalUmatarRecited(jc),
      TefillaCondition.vtenBracha: rules.isVeseinBerachaRecited(jc),
      TefillaCondition.tachanun: tachanun,
      TefillaCondition.vehuRachum:
          tachanunShacharis && (dayOfWeek == JewishDate.monday || dayOfWeek == JewishDate.thursday),
      TefillaCondition.avinuMalkenu: avinuMalkenu,
      TefillaCondition.aseretYemeiTeshuva: aseresYemeiTeshuva,
      TefillaCondition.fastDay: fastDay,
      TefillaCondition.hallel: rules.isHallelRecited(jc),
      TefillaCondition.roshChodesh: jc.isRoshChodesh(),
      TefillaCondition.cholHamoed: jc.isCholHamoed(),
      TefillaCondition.sukkot: jc.isCholHamoedSuccos() || yomTovIndex == JewishCalendar.HOSHANA_RABBA,
      TefillaCondition.omer: inOmer,
      TefillaCondition.ledavid: jewishMonth == JewishDate.ELUL ||
          (jewishMonth == JewishDate.TISHREI && jewishDay <= 21),
      TefillaCondition.tishaBeav: isTishaBeav,
      TefillaCondition.cholHamoedPesach: jc.isCholHamoedPesach(),
      TefillaCondition.fullHallel: rules.isHallelShalemRecited(jc),
      TefillaCondition.motzaeiShabbat: type == TefillaType.maariv && dayOfWeek == JewishDate.sunday,
      TefillaCondition.diasporaOnly: !inIsrael,
      TefillaCondition.shabbat: dayOfWeek == JewishDate.saturday,
      TefillaCondition.yomTov: jc.isYomTovAssurBemelacha(),
      TefillaCondition.mizmorLetoda:
          !(jc.isCholHamoedPesach() || yomTovIndex == JewishCalendar.EREV_PESACH || isErevYomKippur),
      TefillaCondition.lamnatzeach: tachanunShacharis,
      TefillaCondition.magdil: !migdol,
      TefillaCondition.migdol: migdol,
      TefillaCondition.stateOfIsrael: true,
      TefillaCondition.torahReading: torahReading,
    };

    switch (settings.rainOverride) {
      case RainOverride.winter:
        said[TefillaCondition.mashivHaruach] = true;
        said[TefillaCondition.moridHatal] = false;
        said[TefillaCondition.vtenTalUmatar] = true;
        said[TefillaCondition.vtenBracha] = false;
      case RainOverride.summer:
        said[TefillaCondition.mashivHaruach] = false;
        said[TefillaCondition.moridHatal] = true;
        said[TefillaCondition.vtenTalUmatar] = false;
        said[TefillaCondition.vtenBracha] = true;
      case RainOverride.auto:
        break;
    }
    settings.conditionOverrides.forEach((condition, override) {
      switch (override) {
        case ConditionOverride.show:
          said[condition] = true;
        case ConditionOverride.hide:
          said[condition] = false;
        case ConditionOverride.auto:
          break;
      }
    });

    final omerCount = inOmer ? dayOfOmer : null;
    String? omerHebrew;
    if (omerCount != null) {
      final formatted = hebrewFormatter().formatOmer(jc);
      omerHebrew = formatted.isEmpty ? null : formatted;
    }
    final recentlySwitched = settings.rainOverride == RainOverride.auto
        ? _recentlySwitched(date, inIsrael, rules)
        : const <TefillaCondition>{};
    return LiturgyRuling(
      saidToday: Map.unmodifiable(said),
      recentlySwitched: Set.unmodifiable(recentlySwitched),
      omerCount: omerCount,
      omerCountHebrew: omerHebrew,
      dayOfWeek: dayOfWeek,
    );
  }

  static Set<TefillaCondition> _recentlySwitched(CivilDate date, bool inIsrael, LiturgyRules rules) {
    final result = <TefillaCondition>{};
    for (var daysAgo = 0; daysAgo < recentSwitchWindowDays; daysAgo++) {
      final jc = jewishCalendarFor(date.plusDays(-daysAgo), inIsrael: inIsrael);
      if (rules.isMashivHaruachStartDate(jc) || rules.isMashivHaruachEndDate(jc)) {
        result
          ..add(TefillaCondition.mashivHaruach)
          ..add(TefillaCondition.moridHatal);
      }
      if (rules.isVeseinTalUmatarStartDate(jc) || rules.isMashivHaruachEndDate(jc)) {
        result
          ..add(TefillaCondition.vtenTalUmatar)
          ..add(TefillaCondition.vtenBracha);
      }
    }
    return result;
  }
}
