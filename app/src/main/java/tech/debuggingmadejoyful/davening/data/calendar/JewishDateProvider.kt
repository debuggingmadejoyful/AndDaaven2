package tech.debuggingmadejoyful.davening.data.calendar

import com.kosherjava.zmanim.ZmanimCalendar
import com.kosherjava.zmanim.hebrewcalendar.HebrewDateFormatter
import com.kosherjava.zmanim.hebrewcalendar.JewishCalendar
import com.kosherjava.zmanim.util.GeoLocation
import java.time.Clock
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.util.Calendar
import java.util.GregorianCalendar
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.flow.transformLatest
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository

/** Israel vs. diaspora liturgy mode. AUTO detects from the current location. */
enum class IsraelMode(val displayName: String) {
    AUTO("Automatic (from location)"),
    ISRAEL("Israel"),
    DIASPORA("Diaspora")
}

/**
 * The liturgical "today": the Hebrew date that current davening belongs to,
 * which rolls over at sunset rather than midnight.
 */
data class LiturgicalDay(
    val jewishCalendar: JewishCalendar,
    /** e.g. "כ״ז תמוז תשפ״ו" */
    val hebrewDate: String,
    /** e.g. "27 Tammuz 5786" */
    val englishDate: String,
    /** Upcoming Shabbat's parasha, transliterated; "" when none (festival Shabbat). */
    val parsha: String,
    val inIsrael: Boolean,
    /** Null means no location at all — the fixed-18:00 rollover fallback is in use. */
    val location: DaveningLocation?,
    /** When the Hebrew date next advances (sunset, or 18:00 in fallback mode). */
    val nextRolloverAt: Instant
)

/** Result of the pure date computation, before any formatting. */
data class LiturgicalDateResult(val gregorianDate: LocalDate, val nextRolloverAt: Instant)

/**
 * Single source of truth for "today" in halachic terms (roadmap decision #2):
 * after sunset the Hebrew date advances to the next day, so all day-dependent
 * logic must consult this provider and never LocalDate.now() directly.
 */
class JewishDateProvider(
    private val locationRepository: LocationRepository,
    private val preferencesRepository: PreferencesRepository,
    private val clock: Clock = Clock.systemDefaultZone()
) {

    /**
     * The liturgical today, re-emitted when the location or Israel-mode preference
     * changes and again at every sunset rollover while collected. It also re-emits
     * at civil midnight — the LiturgicalDay itself doesn't change then, but
     * consumers that derive civil-day data from it (the zmanim table) must
     * recompute at that point.
     */
    @OptIn(ExperimentalCoroutinesApi::class)
    val today: Flow<LiturgicalDay> =
        combine(locationRepository.location, preferencesRepository.israelMode, ::Pair)
            .transformLatest { (location, mode) ->
                while (true) {
                    val day = liturgicalDay(clock.instant(), location, mode, clock.zone)
                    emit(day)
                    // Sleep until just past the next change point, then recompute.
                    val zone = location?.timeZone?.toZoneId() ?: clock.zone
                    val nextMidnight = clock.instant().atZone(zone).toLocalDate()
                        .plusDays(1).atStartOfDay(zone).toInstant()
                    val nextChange = minOf(day.nextRolloverAt, nextMidnight)
                    val wait = Duration.between(clock.instant(), nextChange).toMillis() + 1_000
                    delay(wait.coerceAtLeast(1_000))
                }
            }
            .flowOn(Dispatchers.Default)

    /** One-shot snapshot of the liturgical today. */
    suspend fun liturgicalToday(): LiturgicalDay = liturgicalDay(
        clock.instant(),
        locationRepository.location.first(),
        preferencesRepository.israelMode.first(),
        clock.zone
    )

    companion object {
        /**
         * Rollover time used when no location is available at all: the Hebrew date
         * advances at a fixed 18:00 local time. A crude but documented fallback
         * (roadmap decision #2) — the Zmanim screen warns when it is in use and
         * points at the location options in Preferences.
         */
        val FALLBACK_ROLLOVER: LocalTime = LocalTime.of(18, 0)

        fun geoLocation(location: DaveningLocation): GeoLocation = GeoLocation(
            location.description,
            location.latitude,
            location.longitude,
            location.elevationMeters,
            location.timeZone
        )

        /** Resolves the effective in-Israel flag from the preference + location (decision #1). */
        fun resolveInIsrael(mode: IsraelMode, location: DaveningLocation?): Boolean = when (mode) {
            IsraelMode.AUTO -> location?.inIsrael ?: false
            IsraelMode.ISRAEL -> true
            IsraelMode.DIASPORA -> false
        }

        /**
         * The Gregorian date whose daytime belongs to the current liturgical day:
         * the civil date at the location until sunset there, and the next civil
         * date from sunset on (Maariv after shkia belongs to the next Hebrew day).
         * The civil date is taken in the location's own timezone, so a manual city
         * far from the device still rolls at that city's sunset.
         */
        fun liturgicalDate(
            now: Instant,
            location: DaveningLocation?,
            fallbackZone: ZoneId
        ): LiturgicalDateResult {
            val zone = location?.timeZone?.toZoneId() ?: fallbackZone
            val civilToday = now.atZone(zone).toLocalDate()
            val todayRollover = rolloverInstant(civilToday, location, zone)
            return if (now.isBefore(todayRollover)) {
                LiturgicalDateResult(civilToday, todayRollover)
            } else {
                val tomorrow = civilToday.plusDays(1)
                LiturgicalDateResult(tomorrow, rolloverInstant(tomorrow, location, zone))
            }
        }

        /** Full computation: date rollover + Israel mode + formatted strings. */
        fun liturgicalDay(
            now: Instant,
            location: DaveningLocation?,
            mode: IsraelMode,
            fallbackZone: ZoneId
        ): LiturgicalDay {
            val (date, nextRolloverAt) = liturgicalDate(now, location, fallbackZone)
            val inIsrael = resolveInIsrael(mode, location)
            val jewishCalendar = JewishCalendar(date).apply { setInIsrael(inIsrael) }

            val hebrewFormatter = HebrewDateFormatter().apply { isHebrewFormat = true }
            val englishFormatter = HebrewDateFormatter().apply { isHebrewFormat = false }
            return LiturgicalDay(
                jewishCalendar = jewishCalendar,
                hebrewDate = hebrewFormatter.format(jewishCalendar),
                englishDate = "${jewishCalendar.jewishDayOfMonth} " +
                    "${englishFormatter.formatMonth(jewishCalendar)} ${jewishCalendar.jewishYear}",
                parsha = englishFormatter.formatParsha(upcomingShabbat(date, inIsrael)),
                inIsrael = inIsrael,
                location = location,
                nextRolloverAt = nextRolloverAt
            )
        }

        /** The coming Shabbat (today, if today is Shabbat) — for the weekly parasha. */
        private fun upcomingShabbat(date: LocalDate, inIsrael: Boolean): JewishCalendar {
            val shabbat = JewishCalendar(date).apply { setInIsrael(inIsrael) }
            while (shabbat.dayOfWeek != Calendar.SATURDAY) shabbat.forward(Calendar.DATE, 1)
            return shabbat
        }

        /** Sunset at [location] on [date]; fixed 18:00 in [zone] when no location. */
        private fun rolloverInstant(
            date: LocalDate,
            location: DaveningLocation?,
            zone: ZoneId
        ): Instant {
            val sunset = location?.let {
                val zmanimCalendar = ZmanimCalendar(geoLocation(it))
                zmanimCalendar.calendar = GregorianCalendar.from(date.atStartOfDay(zone))
                // Null at extreme latitudes where the sun may not set — fall through.
                zmanimCalendar.sunset?.toInstant()
            }
            return sunset ?: date.atTime(FALLBACK_ROLLOVER).atZone(zone).toInstant()
        }
    }
}
