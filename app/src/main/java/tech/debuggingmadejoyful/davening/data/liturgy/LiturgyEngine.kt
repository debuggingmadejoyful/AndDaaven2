package tech.debuggingmadejoyful.davening.data.liturgy

import com.kosherjava.zmanim.hebrewcalendar.HebrewDateFormatter
import com.kosherjava.zmanim.hebrewcalendar.JewishCalendar
import com.kosherjava.zmanim.hebrewcalendar.JewishDate
import com.kosherjava.zmanim.hebrewcalendar.TefilaRules
import java.time.LocalDate
import java.util.Calendar
import tech.debuggingmadejoyful.davening.data.calendar.LiturgicalDay
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType

/** User override for the winter/summer rain insertions (Advanced preferences). */
enum class RainOverride(val displayName: String) {
    AUTO("Automatic"),
    WINTER("Force winter (Mashiv HaRuach / Tal U'Matar)"),
    SUMMER("Force summer (Morid HaTal / V'Ten Bracha)")
}

/** Per-insertion user override (Advanced preferences). */
enum class ConditionOverride(val displayName: String) {
    AUTO("Automatic"),
    SHOW("Always said"),
    HIDE("Never said")
}

/** The Advanced-preferences escape hatches (roadmap decision #3). */
data class LiturgySettings(
    /** Master switch: false disables all highlighting/dimming (ruling becomes null). */
    val enabled: Boolean = true,
    val rainOverride: RainOverride = RainOverride.AUTO,
    val conditionOverrides: Map<TefillaCondition, ConditionOverride> = emptyMap()
)

/** What the engine decided for one liturgical day (and one tefilla). */
data class LiturgyRuling(
    /** For every [TefillaCondition]: is it said on the current liturgical day. */
    val saidToday: Map<TefillaCondition, Boolean>,
    /** Rain insertions within 30 days of their seasonal switch — rendered bold. */
    val recentlySwitched: Set<TefillaCondition>,
    /** 1..49 during the Omer, null otherwise. */
    val omerCount: Int?,
    /** e.g. "ל״ג בעומר"; null outside the Omer. */
    val omerCountHebrew: String?
)

/**
 * Pure rules engine for day-dependent liturgy, layered on KosherJava's TefilaRules +
 * JewishCalendar predicates. The caller supplies the *liturgical* date (already rolled
 * at sunset by JewishDateProvider) — never LocalDate.now().
 */
object LiturgyEngine {

    /** Days after a rain-text switch during which the switched text is emphasised. */
    const val RECENT_SWITCH_WINDOW_DAYS = 30

    fun evaluate(type: TefillaType, day: LiturgicalDay, settings: LiturgySettings): LiturgyRuling? =
        evaluate(type, gregorianDate(day.jewishCalendar), day.inIsrael, settings)

    fun evaluate(
        type: TefillaType,
        date: LocalDate,
        inIsrael: Boolean,
        settings: LiturgySettings
    ): LiturgyRuling? {
        if (!settings.enabled) return null
        val rules = TefilaRules()
        val jc = calendarAt(date, inIsrael)

        // Tachanun differs by service: at Mincha it also looks ahead to tomorrow
        // (e.g. erev Rosh Chodesh). Maariv has no Tachanun-tagged content.
        val tachanunShacharis = rules.isTachanunRecitedShacharis(jc)
        val tachanun = when (type) {
            TefillaType.MINCHA, TefillaType.MINCHA_FAST -> rules.isTachanunRecitedMincha(jc)
            TefillaType.MAARIV -> false
            else -> tachanunShacharis
        }
        val dayOfWeek = jc.dayOfWeek // 1 = Sunday .. 7 = Shabbat
        val yomTovIndex = jc.yomTovIndex
        val aseresYemeiTeshuva =
            jc.jewishMonth == JewishDate.TISHREI && jc.jewishDayOfMonth <= 10
        val fastDay = jc.isTaanis && yomTovIndex != JewishCalendar.YOM_KIPPUR

        val said = mutableMapOf(
            TefillaCondition.YAALEH_VEYAVO to rules.isYaalehVeyavoRecited(jc),
            TefillaCondition.AL_HANISSIM to rules.isAlHanissimRecited(jc),
            TefillaCondition.AL_HANISSIM_CHANUKA to jc.isChanukah,
            TefillaCondition.AL_HANISSIM_PURIM to jc.isPurim,
            TefillaCondition.MASHIV_HARUACH to rules.isMashivHaruachRecited(jc),
            TefillaCondition.MORID_HATAL to rules.isMoridHatalRecited(jc),
            TefillaCondition.VTEN_TAL_UMATAR to rules.isVeseinTalUmatarRecited(jc),
            TefillaCondition.VTEN_BRACHA to rules.isVeseinBerachaRecited(jc),
            TefillaCondition.TACHANUN to tachanun,
            TefillaCondition.VEHU_RACHUM to
                (tachanunShacharis && (dayOfWeek == Calendar.MONDAY || dayOfWeek == Calendar.THURSDAY)),
            TefillaCondition.AVINU_MALKENU to
                (aseresYemeiTeshuva ||
                    (fastDay && yomTovIndex != JewishCalendar.TISHA_BEAV)),
            TefillaCondition.ASERET_YEMEI_TESHUVA to aseresYemeiTeshuva,
            TefillaCondition.FAST_DAY to fastDay,
            TefillaCondition.HALLEL to rules.isHallelRecited(jc),
            TefillaCondition.ROSH_CHODESH to jc.isRoshChodesh,
            TefillaCondition.CHOL_HAMOED to jc.isCholHamoed,
            TefillaCondition.SUKKOT to
                (jc.isCholHamoedSuccos || yomTovIndex == JewishCalendar.HOSHANA_RABBA),
            TefillaCondition.OMER to (jc.dayOfOmer in 1..49),
            TefillaCondition.LEDAVID to
                (jc.jewishMonth == JewishDate.ELUL ||
                    (jc.jewishMonth == JewishDate.TISHREI && jc.jewishDayOfMonth <= 21))
        )

        when (settings.rainOverride) {
            RainOverride.WINTER -> {
                said[TefillaCondition.MASHIV_HARUACH] = true
                said[TefillaCondition.MORID_HATAL] = false
                said[TefillaCondition.VTEN_TAL_UMATAR] = true
                said[TefillaCondition.VTEN_BRACHA] = false
            }
            RainOverride.SUMMER -> {
                said[TefillaCondition.MASHIV_HARUACH] = false
                said[TefillaCondition.MORID_HATAL] = true
                said[TefillaCondition.VTEN_TAL_UMATAR] = false
                said[TefillaCondition.VTEN_BRACHA] = true
            }
            RainOverride.AUTO -> Unit
        }
        for ((condition, override) in settings.conditionOverrides) {
            when (override) {
                ConditionOverride.SHOW -> said[condition] = true
                ConditionOverride.HIDE -> said[condition] = false
                ConditionOverride.AUTO -> Unit
            }
        }

        val omerCount = jc.dayOfOmer.takeIf { it in 1..49 }
        val omerHebrew = omerCount?.let {
            HebrewDateFormatter().apply { isHebrewFormat = true }.formatOmer(jc).ifEmpty { null }
        }
        return LiturgyRuling(
            saidToday = said,
            recentlySwitched = recentlySwitched(date, inIsrael, rules),
            omerCount = omerCount,
            omerCountHebrew = omerHebrew
        )
    }

    /**
     * The rain-text conditions whose seasonal switch happened within the last 30 days:
     * Mashiv HaRuach flips on 22 Tishrei and 15 Nissan; V'Ten Tal U'Matar starts on its
     * own date (7 Cheshvan in Israel, ~Dec 4/5 in the diaspora) and also ends 15 Nissan.
     */
    private fun recentlySwitched(
        date: LocalDate,
        inIsrael: Boolean,
        rules: TefilaRules
    ): Set<TefillaCondition> {
        val result = mutableSetOf<TefillaCondition>()
        for (daysAgo in 0 until RECENT_SWITCH_WINDOW_DAYS) {
            val jc = calendarAt(date.minusDays(daysAgo.toLong()), inIsrael)
            if (rules.isMashivHaruachStartDate(jc) || rules.isMashivHaruachEndDate(jc)) {
                result += TefillaCondition.MASHIV_HARUACH
                result += TefillaCondition.MORID_HATAL
            }
            if (rules.isVeseinTalUmatarStartDate(jc) || rules.isMashivHaruachEndDate(jc)) {
                result += TefillaCondition.VTEN_TAL_UMATAR
                result += TefillaCondition.VTEN_BRACHA
            }
        }
        return result
    }

    private fun calendarAt(date: LocalDate, inIsrael: Boolean): JewishCalendar =
        JewishCalendar(date).apply { setInIsrael(inIsrael) }

    /** The Gregorian date a JewishCalendar currently points at (its month is 0-based). */
    fun gregorianDate(jc: JewishDate): LocalDate =
        LocalDate.of(jc.gregorianYear, jc.gregorianMonth + 1, jc.gregorianDayOfMonth)
}
