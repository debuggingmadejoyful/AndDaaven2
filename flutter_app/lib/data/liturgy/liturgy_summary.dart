import '../calendar/hebrew_calendar.dart';
import '../calendar/jewish_date_provider.dart';
import '../calendar/zmanim_calculator.dart';
import '../tefilla/tefilla_condition.dart';
import '../tefilla/tefilla_type.dart';
import 'liturgy_engine.dart';

List<String> liturgicalBadges(
  LiturgicalDay day,
  LiturgyRuling? shacharitRuling,
  LiturgyRuling? minchaRuling,
) {
  final jc = day.jewishCalendar;
  final yomTovIndex = jc.getYomTovIndex();
  final jewishMonth = jc.getJewishMonth();
  final jewishDay = jc.getJewishDayOfMonth();
  final badges = <String>[];

  if (jc.isRoshChodesh()) {
    badges.add('Rosh Chodesh');
  }
  if (jc.isChanukah()) {
    badges.add('Chanukah');
  }
  if (yomTovIndex == JewishCalendar.PURIM) {
    badges.add('Purim');
  } else if (yomTovIndex == JewishCalendar.SHUSHAN_PURIM) {
    badges.add('Shushan Purim');
  }
  if (yomTovIndex == JewishCalendar.TISHA_BEAV) {
    badges.add("Tisha B'Av");
  } else if (jc.isTaanis() && yomTovIndex != JewishCalendar.YOM_KIPPUR) {
    badges.add('Fast day');
  }
  if (jc.isCholHamoed()) {
    badges.add('Chol HaMoed');
  }
  if (jewishMonth == JewishDate.TISHREI && jewishDay <= 10) {
    badges.add('Aseret Yemei Teshuva');
  }

  final rawOmer = jc.getDayOfOmer();
  final omer = shacharitRuling?.omerCount ?? (rawOmer >= 1 && rawOmer <= 49 ? rawOmer : null);
  if (omer != null) {
    badges.add('Day $omer of the Omer');
  }

  if (shacharitRuling != null) {
    if (shacharitRuling.isSaid(TefillaCondition.fullHallel)) {
      badges.add('Full Hallel');
    } else if (shacharitRuling.isSaid(TefillaCondition.hallel)) {
      badges.add('Half Hallel');
    }

    if (!shacharitRuling.isSaid(TefillaCondition.shabbat) &&
        !shacharitRuling.isSaid(TefillaCondition.yomTov)) {
      if (!shacharitRuling.isSaid(TefillaCondition.tachanun)) {
        badges.add('No Tachanun');
      } else if (minchaRuling != null && !minchaRuling.isSaid(TefillaCondition.tachanun)) {
        badges.add('No Tachanun at Mincha');
      }
    }

    if (shacharitRuling.isSaid(TefillaCondition.mashivHaruach)) {
      badges.add('Mashiv HaRuach');
    } else if (shacharitRuling.isSaid(TefillaCondition.moridHatal)) {
      badges.add('Morid HaTal');
    }

    if (shacharitRuling.isSaid(TefillaCondition.vtenTalUmatar)) {
      badges.add("V'Ten Tal U'Matar");
    }
  }

  return badges;
}

TefillaType suggestedTefilla(DateTime now, ZmanimTable? zmanim) {
  if (zmanim != null) {
    final alos = _zmanTime(zmanim, Zman.alos);
    final minchaGedola = _zmanTime(zmanim, Zman.minchaGedola);
    final sunset = _zmanTime(zmanim, Zman.sunset);
    if (minchaGedola != null && sunset != null) {
      if (alos != null && now.isBefore(alos)) return TefillaType.maariv;
      if (now.isBefore(minchaGedola)) return TefillaType.shacharit;
      if (now.isBefore(sunset)) return TefillaType.mincha;
      return TefillaType.maariv;
    }
  }
  final hour = now.hour;
  if (hour < 5) return TefillaType.maariv;
  if (hour < 13) return TefillaType.shacharit;
  if (hour < 18) return TefillaType.mincha;
  return TefillaType.maariv;
}

DateTime? _zmanTime(ZmanimTable table, Zman zman) {
  for (final entry in table.entries) {
    if (entry.zman == zman) return entry.time;
  }
  return null;
}

List<TefillaType> seasonalOccasionTefillot(LiturgicalDay day) {
  final jc = day.jewishCalendar;
  final yomTovIndex = jc.getYomTovIndex();
  final jewishMonth = jc.getJewishMonth();
  final jewishDay = jc.getJewishDayOfMonth();
  final result = <TefillaType>[];

  if (jc.isChanukah()) {
    result.add(TefillaType.chanukka);
  }
  final isAdar13 = ((jewishMonth == JewishDate.ADAR && !jc.isJewishLeapYear()) ||
          jewishMonth == JewishDate.ADAR_II) &&
      jewishDay == 13;
  if (yomTovIndex == JewishCalendar.PURIM ||
      yomTovIndex == JewishCalendar.SHUSHAN_PURIM ||
      yomTovIndex == JewishCalendar.FAST_OF_ESTHER ||
      isAdar13) {
    result.add(TefillaType.esther);
  }
  final beforeTishaBeav = jewishMonth == JewishDate.AV && jewishDay >= 4 && jewishDay <= 9;
  if (jewishDay >= 4 && jewishDay <= 15 && !beforeTishaBeav) {
    result.add(TefillaType.kiddushLevana);
  }
  return result;
}
