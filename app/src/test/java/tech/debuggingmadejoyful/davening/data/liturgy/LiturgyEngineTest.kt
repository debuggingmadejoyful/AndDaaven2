package tech.debuggingmadejoyful.davening.data.liturgy

import com.kosherjava.zmanim.hebrewcalendar.JewishCalendar
import com.kosherjava.zmanim.hebrewcalendar.JewishDate
import java.time.LocalDate
import java.util.Calendar
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType

/**
 * Rules-engine tests against known dates. Dates are constructed from the Hebrew
 * calendar (via KosherJava) so the assertions read as halachic facts.
 */
class LiturgyEngineTest {

    private val defaults = LiturgySettings()

    private fun dateOf(jewishYear: Int, jewishMonth: Int, jewishDay: Int): LocalDate =
        LiturgyEngine.gregorianDate(JewishCalendar(jewishYear, jewishMonth, jewishDay))

    private fun evaluate(
        date: LocalDate,
        inIsrael: Boolean = false,
        type: TefillaType = TefillaType.SHACHARIT,
        settings: LiturgySettings = defaults
    ): LiturgyRuling = LiturgyEngine.evaluate(type, date, inIsrael, settings)!!

    private fun LiturgyRuling.said(condition: TefillaCondition): Boolean =
        saidToday.getValue(condition)

    // --- Rosh Chodesh ---

    @Test
    fun `rosh chodesh - yaaleh veyavo and hallel said, tachanun not`() {
        val ruling = evaluate(dateOf(5786, JewishDate.IYAR, 1))
        assertTrue(ruling.said(TefillaCondition.YAALEH_VEYAVO))
        assertTrue(ruling.said(TefillaCondition.HALLEL))
        assertTrue(ruling.said(TefillaCondition.ROSH_CHODESH))
        assertFalse(ruling.said(TefillaCondition.TACHANUN))
        assertFalse(ruling.said(TefillaCondition.AL_HANISSIM))
    }

    // --- Plain weekday ---

    @Test
    fun `plain weekday - tachanun said, insertions not`() {
        // A mid-Cheshvan Wednesday: no Rosh Chodesh, festival or fast anywhere near.
        val date = firstMatching(5787, JewishDate.CHESHVAN, 11) { it.dayOfWeek == Calendar.WEDNESDAY }
        val ruling = evaluate(date)
        assertTrue(ruling.said(TefillaCondition.TACHANUN))
        assertFalse(ruling.said(TefillaCondition.YAALEH_VEYAVO))
        assertFalse(ruling.said(TefillaCondition.HALLEL))
        assertFalse(ruling.said(TefillaCondition.AL_HANISSIM))
        assertFalse(ruling.said(TefillaCondition.OMER))
        assertNull(ruling.omerCount)
    }

    @Test
    fun `vehu rachum only on monday and thursday when tachanun is said`() {
        val monday = firstMatching(5787, JewishDate.CHESHVAN, 11) { it.dayOfWeek == Calendar.MONDAY }
        val wednesday = firstMatching(5787, JewishDate.CHESHVAN, 11) { it.dayOfWeek == Calendar.WEDNESDAY }
        assertTrue(evaluate(monday).said(TefillaCondition.VEHU_RACHUM))
        assertFalse(evaluate(wednesday).said(TefillaCondition.VEHU_RACHUM))
    }

    // --- Chanuka / Purim ---

    @Test
    fun `chanuka - al hanissim and hallel said, tachanun not`() {
        val ruling = evaluate(dateOf(5786, JewishDate.KISLEV, 26))
        assertTrue(ruling.said(TefillaCondition.AL_HANISSIM))
        assertTrue(ruling.said(TefillaCondition.AL_HANISSIM_CHANUKA))
        assertFalse(ruling.said(TefillaCondition.AL_HANISSIM_PURIM))
        assertTrue(ruling.said(TefillaCondition.HALLEL))
        assertFalse(ruling.said(TefillaCondition.TACHANUN))
    }

    @Test
    fun `purim - al hanissim for purim said`() {
        val adar = purimMonth(5786)
        val ruling = evaluate(dateOf(5786, adar, 14))
        assertTrue(ruling.said(TefillaCondition.AL_HANISSIM))
        assertTrue(ruling.said(TefillaCondition.AL_HANISSIM_PURIM))
        assertFalse(ruling.said(TefillaCondition.AL_HANISSIM_CHANUKA))
        assertFalse(ruling.said(TefillaCondition.TACHANUN))
    }

    // --- Rain insertions, Israel vs. diaspora ---

    @Test
    fun `vten tal umatar starts 7 Cheshvan in Israel but not in the diaspora`() {
        val cheshvan7 = dateOf(5787, JewishDate.CHESHVAN, 7)
        assertTrue(evaluate(cheshvan7, inIsrael = true).said(TefillaCondition.VTEN_TAL_UMATAR))
        assertFalse(evaluate(cheshvan7, inIsrael = false).said(TefillaCondition.VTEN_TAL_UMATAR))
        assertTrue(evaluate(cheshvan7, inIsrael = false).said(TefillaCondition.VTEN_BRACHA))

        val cheshvan6 = dateOf(5787, JewishDate.CHESHVAN, 6)
        assertFalse(evaluate(cheshvan6, inIsrael = true).said(TefillaCondition.VTEN_TAL_UMATAR))
    }

    @Test
    fun `vten tal umatar in the diaspora starts in early December`() {
        assertFalse(evaluate(LocalDate.of(2026, 11, 20)).said(TefillaCondition.VTEN_TAL_UMATAR))
        assertTrue(evaluate(LocalDate.of(2026, 12, 10)).said(TefillaCondition.VTEN_TAL_UMATAR))
        assertFalse(evaluate(LocalDate.of(2026, 12, 10)).said(TefillaCondition.VTEN_BRACHA))
    }

    @Test
    fun `mashiv haruach in winter, morid hatal in summer`() {
        val winter = evaluate(dateOf(5787, JewishDate.CHESHVAN, 11))
        assertTrue(winter.said(TefillaCondition.MASHIV_HARUACH))
        assertFalse(winter.said(TefillaCondition.MORID_HATAL))

        val summer = evaluate(dateOf(5786, JewishDate.IYAR, 4))
        assertFalse(summer.said(TefillaCondition.MASHIV_HARUACH))
        assertTrue(summer.said(TefillaCondition.MORID_HATAL))
    }

    @Test
    fun `rain text is marked recently-switched for 30 days after the switch`() {
        // 25 Tishrei: Mashiv HaRuach began 3 days earlier on Shemini Atzeres (22 Tishrei).
        val justSwitched = evaluate(dateOf(5787, JewishDate.TISHREI, 25))
        assertTrue(TefillaCondition.MASHIV_HARUACH in justSwitched.recentlySwitched)

        // Mid-Shevat: both switches (22 Tishrei and early December) are over 30 days back.
        val longSettled = evaluate(dateOf(5786, JewishDate.SHEVAT, 15))
        assertTrue(longSettled.recentlySwitched.isEmpty())
    }

    // --- Omer ---

    @Test
    fun `omer count on lag baomer`() {
        val ruling = evaluate(dateOf(5786, JewishDate.IYAR, 18))
        assertTrue(ruling.said(TefillaCondition.OMER))
        assertEquals(33, ruling.omerCount)
        assertNotNull(ruling.omerCountHebrew)
    }

    // --- Elul / Aseret Yemei Teshuva ---

    @Test
    fun `ledavid from rosh chodesh elul through sukkot`() {
        assertTrue(evaluate(dateOf(5786, JewishDate.ELUL, 10)).said(TefillaCondition.LEDAVID))
        assertTrue(evaluate(dateOf(5787, JewishDate.TISHREI, 5)).said(TefillaCondition.LEDAVID))
        assertFalse(evaluate(dateOf(5787, JewishDate.CHESHVAN, 12)).said(TefillaCondition.LEDAVID))
    }

    @Test
    fun `aseret yemei teshuva additions said between rosh hashana and yom kippur`() {
        val ruling = evaluate(dateOf(5787, JewishDate.TISHREI, 5))
        assertTrue(ruling.said(TefillaCondition.ASERET_YEMEI_TESHUVA))
        assertTrue(ruling.said(TefillaCondition.AVINU_MALKENU))
        assertFalse(
            evaluate(dateOf(5787, JewishDate.CHESHVAN, 12)).said(TefillaCondition.ASERET_YEMEI_TESHUVA)
        )
    }

    // --- Fast days ---

    @Test
    fun `fast day - aneinu and avinu malkenu said`() {
        // 10 Teves is a fast every year and never falls on Shabbat.
        val ruling = evaluate(dateOf(5786, JewishDate.TEVES, 10))
        assertTrue(ruling.said(TefillaCondition.FAST_DAY))
        assertTrue(ruling.said(TefillaCondition.AVINU_MALKENU))
    }

    // --- Tachanun by service ---

    @Test
    fun `erev rosh chodesh - tachanun said at shacharit but not at mincha`() {
        val erevRoshChodesh = firstErevRoshChodeshOnWeekday(5787)
        assertTrue(
            evaluate(erevRoshChodesh, type = TefillaType.SHACHARIT).said(TefillaCondition.TACHANUN)
        )
        assertFalse(
            evaluate(erevRoshChodesh, type = TefillaType.MINCHA).said(TefillaCondition.TACHANUN)
        )
    }

    @Test
    fun `maariv never has tachanun`() {
        val date = firstMatching(5787, JewishDate.CHESHVAN, 11) { it.dayOfWeek == Calendar.WEDNESDAY }
        assertFalse(evaluate(date, type = TefillaType.MAARIV).said(TefillaCondition.TACHANUN))
    }

    // --- Overrides (roadmap decision #3) ---

    @Test
    fun `master switch off returns no ruling`() {
        assertNull(
            LiturgyEngine.evaluate(
                TefillaType.SHACHARIT,
                dateOf(5786, JewishDate.IYAR, 1),
                false,
                LiturgySettings(enabled = false)
            )
        )
    }

    @Test
    fun `per-condition overrides force show and hide`() {
        val roshChodesh = dateOf(5786, JewishDate.IYAR, 1)
        val settings = LiturgySettings(
            conditionOverrides = mapOf(
                TefillaCondition.YAALEH_VEYAVO to ConditionOverride.HIDE,
                TefillaCondition.TACHANUN to ConditionOverride.SHOW
            )
        )
        val ruling = evaluate(roshChodesh, settings = settings)
        assertFalse(ruling.said(TefillaCondition.YAALEH_VEYAVO))
        assertTrue(ruling.said(TefillaCondition.TACHANUN))
    }

    @Test
    fun `rain override forces the summer texts in mid-winter`() {
        val winter = dateOf(5787, JewishDate.TEVES, 5)
        val ruling = evaluate(winter, settings = LiturgySettings(rainOverride = RainOverride.SUMMER))
        assertFalse(ruling.said(TefillaCondition.MASHIV_HARUACH))
        assertTrue(ruling.said(TefillaCondition.MORID_HATAL))
        assertFalse(ruling.said(TefillaCondition.VTEN_TAL_UMATAR))
        assertTrue(ruling.said(TefillaCondition.VTEN_BRACHA))
    }

    // --- helpers ---

    /** The first date on/after the given Hebrew date matching [predicate]. */
    private fun firstMatching(
        jewishYear: Int,
        jewishMonth: Int,
        jewishDay: Int,
        predicate: (JewishCalendar) -> Boolean
    ): LocalDate {
        var date = dateOf(jewishYear, jewishMonth, jewishDay)
        repeat(7) {
            if (predicate(JewishCalendar(date))) return date
            date = date.plusDays(1)
        }
        throw AssertionError("no matching day found within a week")
    }

    /** The first erev Rosh Chodesh (29th of a month) in the year falling on Mon-Thu. */
    private fun firstErevRoshChodeshOnWeekday(jewishYear: Int): LocalDate {
        for (month in listOf(
            JewishDate.CHESHVAN, JewishDate.KISLEV, JewishDate.SHEVAT, JewishDate.IYAR
        )) {
            val date = dateOf(jewishYear, month, 29)
            val jc = JewishCalendar(date)
            if (jc.isErevRoshChodesh &&
                jc.dayOfWeek in Calendar.MONDAY..Calendar.THURSDAY
            ) return date
        }
        throw AssertionError("no weekday erev rosh chodesh found")
    }

    /** Purim's month: Adar, or Adar II in a leap year. */
    private fun purimMonth(jewishYear: Int): Int =
        if (JewishCalendar(jewishYear, JewishDate.TISHREI, 1).isJewishLeapYear) JewishDate.ADAR_II
        else JewishDate.ADAR
}
