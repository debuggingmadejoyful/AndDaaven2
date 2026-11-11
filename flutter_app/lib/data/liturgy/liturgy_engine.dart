import 'package:kosher_dart/kosher_dart.dart';

import '../calendar/civil_time.dart';
import '../calendar/jewish_date_provider.dart';
import '../calendar/kosher_support.dart';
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
  });

  final Map<TefillaCondition, bool> saidToday;
  final Set<TefillaCondition> recentlySwitched;
  final int? omerCount;
  final String? omerCountHebrew;

  bool isSaid(TefillaCondition condition) => saidToday[condition] ?? true;
}

abstract final class LiturgyEngine {
  static const int recentSwitchWindowDays = 30;

  static LiturgyRuling? evaluateDay(TefillaType type, LiturgicalDay day, LiturgySettings settings) =>
      evaluate(type, day.gregorianDate, day.inIsrael, settings);

  static LiturgyRuling? evaluate(
    TefillaType type,
    CivilDate date,
    bool inIsrael,
    LiturgySettings settings,
  ) {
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
    final yomTovIndex = jc.getYomTovIndex();
    final aseresYemeiTeshuva = jc.getJewishMonth() == JewishDate.TISHREI && jc.getJewishDayOfMonth() <= 10;
    final fastDay = jc.isTaanis() && yomTovIndex != JewishCalendar.YOM_KIPPUR;
    final dayOfOmer = jc.getDayOfOmer();
    final inOmer = dayOfOmer >= 1 && dayOfOmer <= 49;

    final said = <TefillaCondition, bool>{
      TefillaCondition.yaalehVeyavo: rules.isYaalehVeyavoRecited(jc),
      TefillaCondition.alHanissim: rules.isAlHanissimRecited(jc),
      TefillaCondition.alHanissimChanuka: jc.isChanukah(),
      TefillaCondition.alHanissimPurim: jc.isPurim(),
      TefillaCondition.mashivHaruach: rules.isMashivHaruachRecited(jc),
      TefillaCondition.moridHatal: rules.isMoridHatalRecited(jc),
      TefillaCondition.vtenTalUmatar: rules.isVeseinTalUmatarRecited(jc),
      TefillaCondition.vtenBracha: rules.isVeseinBerachaRecited(jc),
      TefillaCondition.tachanun: tachanun,
      TefillaCondition.vehuRachum:
          tachanunShacharis && (dayOfWeek == JewishDate.monday || dayOfWeek == JewishDate.thursday),
      TefillaCondition.avinuMalkenu:
          aseresYemeiTeshuva || (fastDay && yomTovIndex != JewishCalendar.TISHA_BEAV),
      TefillaCondition.aseretYemeiTeshuva: aseresYemeiTeshuva,
      TefillaCondition.fastDay: fastDay,
      TefillaCondition.hallel: rules.isHallelRecited(jc),
      TefillaCondition.roshChodesh: jc.isRoshChodesh(),
      TefillaCondition.cholHamoed: jc.isCholHamoed(),
      TefillaCondition.sukkot: jc.isCholHamoedSuccos() || yomTovIndex == JewishCalendar.HOSHANA_RABBA,
      TefillaCondition.omer: inOmer,
      TefillaCondition.ledavid: jc.getJewishMonth() == JewishDate.ELUL ||
          (jc.getJewishMonth() == JewishDate.TISHREI && jc.getJewishDayOfMonth() <= 21),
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
    return LiturgyRuling(
      saidToday: Map.unmodifiable(said),
      recentlySwitched: Set.unmodifiable(_recentlySwitched(date, inIsrael, rules)),
      omerCount: omerCount,
      omerCountHebrew: omerHebrew,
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
