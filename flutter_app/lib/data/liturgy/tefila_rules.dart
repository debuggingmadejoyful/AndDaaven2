import '../calendar/hebrew_calendar.dart';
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
}
