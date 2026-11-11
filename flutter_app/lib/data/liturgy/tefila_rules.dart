import 'package:kosher_dart/kosher_dart.dart';

import '../calendar/kosher_support.dart';

class LiturgyRules extends TefilaRules {
  LiturgyRules();

  bool isYaalehVeyavoRecited(KosherJavaJewishCalendar jc) =>
      jc.isPesach() ||
      jc.isShavuos() ||
      jc.isRoshHashana() ||
      jc.isYomKippur() ||
      jc.isSuccos() ||
      jc.isShminiAtzeres() ||
      jc.isSimchasTorah() ||
      jc.isRoshChodesh();

  bool isAlHanissimRecited(KosherJavaJewishCalendar jc) => jc.isPurim() || jc.isChanukah();

  @override
  bool isVeseinTalUmatarStartDate(JewishCalendar jewishCalendar) {
    if (jewishCalendar.inIsrael) {
      return jewishCalendar.getJewishMonth() == JewishDate.CHESHVAN && jewishCalendar.getJewishDayOfMonth() == 7;
    }
    final dayOfWeek = jewishCalendar.getDayOfWeek();
    if (dayOfWeek == JewishDate.saturday) return false;
    final elapsed = jewishCalendar.getTekufasTishreiElapsedDays();
    if (dayOfWeek == JewishDate.sunday) return elapsed == 48 || elapsed == 47;
    return elapsed == 47;
  }
}
