package tech.debuggingmadejoyful.davening.data.calendar

import com.kosherjava.zmanim.hebrewcalendar.JewishCalendar
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Tests for the pure companion logic in [JewishDateProvider] and
 * [LocationRepository.isInIsrael]. Only the static functions are exercised —
 * neither [JewishDateProvider] nor [LocationRepository] is instantiated, since
 * both need an Android [android.content.Context] / live repositories.
 *
 * Hebrew-calendar day numbers are never hardcoded from prior knowledge; every
 * expectation is derived from [JewishCalendar]'s own `LocalDate` constructor,
 * so these tests pin the sunset-rollover logic, not KosherJava's Hebrew date
 * conversion.
 */
class JewishDateProviderTest {

    private fun instantAt(date: LocalDate, time: LocalTime, zoneId: String): Instant =
        date.atTime(time).atZone(ZoneId.of(zoneId)).toInstant()

    private val jerusalem = CityPreset.JERUSALEM.toLocation()
    private val newYork = CityPreset.NEW_YORK.toLocation()

    // --- liturgicalDate: sunset rollover -----------------------------------------------

    @Test
    fun `liturgicalDate before sunset returns same civil day`() {
        val now = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(12, 0), "Asia/Jerusalem")

        val result = JewishDateProvider.liturgicalDate(now, jerusalem, ZoneId.of("Asia/Jerusalem"))

        assertEquals(LocalDate.of(2026, 7, 12), result.gregorianDate)
    }

    @Test
    fun `liturgicalDate after sunset returns next civil day`() {
        val now = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(23, 0), "Asia/Jerusalem")

        val result = JewishDateProvider.liturgicalDate(now, jerusalem, ZoneId.of("Asia/Jerusalem"))

        assertEquals(LocalDate.of(2026, 7, 13), result.gregorianDate)
    }

    @Test
    fun `liturgicalDate after midnight before dawn does not double advance`() {
        val now = instantAt(LocalDate.of(2026, 7, 13), LocalTime.of(0, 30), "Asia/Jerusalem")

        val result = JewishDateProvider.liturgicalDate(now, jerusalem, ZoneId.of("Asia/Jerusalem"))

        assertEquals(LocalDate.of(2026, 7, 13), result.gregorianDate)
    }

    @Test
    fun `nextRolloverAt lands on the correct evening sunset`() {
        val zone = ZoneId.of("Asia/Jerusalem")

        val beforeSunset = JewishDateProvider.liturgicalDate(
            instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(12, 0), "Asia/Jerusalem"),
            jerusalem,
            zone
        )
        val beforeRollover = beforeSunset.nextRolloverAt.atZone(zone)
        assertEquals(LocalDate.of(2026, 7, 12), beforeRollover.toLocalDate())
        assertTrue(beforeRollover.toLocalTime().isAfter(LocalTime.of(19, 0)))
        assertTrue(beforeRollover.toLocalTime().isBefore(LocalTime.of(20, 30)))

        val afterSunset = JewishDateProvider.liturgicalDate(
            instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(23, 0), "Asia/Jerusalem"),
            jerusalem,
            zone
        )
        val afterRollover = afterSunset.nextRolloverAt.atZone(zone)
        assertEquals(LocalDate.of(2026, 7, 13), afterRollover.toLocalDate())
        assertTrue(afterRollover.toLocalTime().isAfter(LocalTime.of(19, 0)))
        assertTrue(afterRollover.toLocalTime().isBefore(LocalTime.of(20, 30)))
    }

    // --- liturgicalDate: fixed 18:00 fallback when there is no location ----------------

    @Test
    fun `fallback rollover before 1800 keeps same day`() {
        val fallbackZone = ZoneId.of("Africa/Johannesburg")
        val now = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(17, 59), "Africa/Johannesburg")

        val result = JewishDateProvider.liturgicalDate(now, null, fallbackZone)

        assertEquals(LocalDate.of(2026, 7, 12), result.gregorianDate)
        assertEquals(
            instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(18, 0), "Africa/Johannesburg"),
            result.nextRolloverAt
        )
    }

    @Test
    fun `fallback rollover at exactly 1800 advances to next day`() {
        val fallbackZone = ZoneId.of("Africa/Johannesburg")
        val now = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(18, 0), "Africa/Johannesburg")

        val result = JewishDateProvider.liturgicalDate(now, null, fallbackZone)

        assertEquals(LocalDate.of(2026, 7, 13), result.gregorianDate)
    }

    // --- liturgicalDate: manual city location rolls over at its own sunset -------------

    @Test
    fun `same instant rolls over differently for different manual locations`() {
        // 23:00 in Jerusalem (well after its sunset) is mid-afternoon in New York.
        val now = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(23, 0), "Asia/Jerusalem")

        val jerusalemResult =
            JewishDateProvider.liturgicalDate(now, jerusalem, ZoneId.of("Asia/Jerusalem"))
        val newYorkResult =
            JewishDateProvider.liturgicalDate(now, newYork, ZoneId.of("America/New_York"))

        assertEquals(LocalDate.of(2026, 7, 13), jerusalemResult.gregorianDate)
        assertEquals(LocalDate.of(2026, 7, 12), newYorkResult.gregorianDate)
    }

    @Test
    fun `winter sunset in Jerusalem precedes the fixed 1800 fallback`() {
        val zone = ZoneId.of("Asia/Jerusalem")
        val date = LocalDate.of(2026, 1, 15)

        // At 18:00, Jerusalem's real (earlier, winter) sunset has already passed.
        val eighteenHundred = JewishDateProvider.liturgicalDate(
            instantAt(date, LocalTime.of(18, 0), "Asia/Jerusalem"),
            jerusalem,
            zone
        )
        assertEquals(date.plusDays(1), eighteenHundred.gregorianDate)

        // At 17:30 the fixed-18:00 fallback has NOT yet rolled over...
        val fallbackAt1730 = JewishDateProvider.liturgicalDate(
            instantAt(date, LocalTime.of(17, 30), "Asia/Jerusalem"),
            null,
            zone
        )
        assertEquals(date, fallbackAt1730.gregorianDate)

        // ...but Jerusalem's real winter sunset (~17:00) already has, at the same clock time.
        val jerusalemAt1730 = JewishDateProvider.liturgicalDate(
            instantAt(date, LocalTime.of(17, 30), "Asia/Jerusalem"),
            jerusalem,
            zone
        )
        assertEquals(date.plusDays(1), jerusalemAt1730.gregorianDate)
    }

    // --- resolveInIsrael -----------------------------------------------------------------

    @Test
    fun `resolveInIsrael resolves AUTO ISRAEL and DIASPORA modes`() {
        assertTrue(JewishDateProvider.resolveInIsrael(IsraelMode.AUTO, jerusalem))
        assertFalse(JewishDateProvider.resolveInIsrael(IsraelMode.AUTO, newYork))
        assertFalse(JewishDateProvider.resolveInIsrael(IsraelMode.AUTO, null))
        assertTrue(JewishDateProvider.resolveInIsrael(IsraelMode.ISRAEL, newYork))
        assertTrue(JewishDateProvider.resolveInIsrael(IsraelMode.ISRAEL, null))
        assertFalse(JewishDateProvider.resolveInIsrael(IsraelMode.DIASPORA, jerusalem))
    }

    // --- LocationRepository.isInIsrael ----------------------------------------------------

    @Test
    fun `isInIsrael bounding box classifies cities correctly`() {
        assertTrue(LocationRepository.isInIsrael(31.778, 35.235)) // Jerusalem
        assertTrue(LocationRepository.isInIsrael(29.558, 34.951)) // Eilat
        assertTrue(LocationRepository.isInIsrael(32.99, 35.69)) // Katzrin / Golan
        assertFalse(LocationRepository.isInIsrael(31.95, 35.93)) // Amman, Jordan
        assertFalse(LocationRepository.isInIsrael(30.04, 31.24)) // Cairo
        assertFalse(LocationRepository.isInIsrael(40.65, -73.95)) // New York
    }

    // --- liturgicalDay: end-to-end ---------------------------------------------------------

    @Test
    fun `liturgicalDay end to end computes Israel date and formatted strings`() {
        val zone = ZoneId.of("Asia/Jerusalem")
        val noon = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(12, 0), "Asia/Jerusalem")

        val day = JewishDateProvider.liturgicalDay(noon, jerusalem, IsraelMode.AUTO, zone)

        assertTrue(day.inIsrael)
        assertTrue(day.jewishCalendar.inIsrael)
        assertTrue(day.hebrewDate.isNotEmpty())
        assertTrue(
            "expected Hebrew letters in '${day.hebrewDate}'",
            day.hebrewDate.any { it.code in 0x0590..0x05FF }
        )
        assertTrue(
            "unexpected english date format '${day.englishDate}'",
            Regex("""\d{1,2} \w+ 5786""").matches(day.englishDate)
        )

        val expectedToday = JewishCalendar(LocalDate.of(2026, 7, 12))
        assertEquals(expectedToday.jewishYear, day.jewishCalendar.jewishYear)
        assertEquals(expectedToday.jewishMonth, day.jewishCalendar.jewishMonth)
        assertEquals(expectedToday.jewishDayOfMonth, day.jewishCalendar.jewishDayOfMonth)

        // Same call at 23:00 (after sunset) rolls the liturgical day forward by one civil day.
        val night = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(23, 0), "Asia/Jerusalem")
        val nightDay = JewishDateProvider.liturgicalDay(night, jerusalem, IsraelMode.AUTO, zone)

        val expectedTomorrow = JewishCalendar(LocalDate.of(2026, 7, 13))
        assertEquals(expectedTomorrow.jewishYear, nightDay.jewishCalendar.jewishYear)
        assertEquals(expectedTomorrow.jewishMonth, nightDay.jewishCalendar.jewishMonth)
        assertEquals(expectedTomorrow.jewishDayOfMonth, nightDay.jewishCalendar.jewishDayOfMonth)
        assertNotEquals(day.jewishCalendar.jewishDayOfMonth, nightDay.jewishCalendar.jewishDayOfMonth)
    }

    @Test
    fun `liturgicalDay Israel mode switching changes inIsrael on the jewish calendar`() {
        val zone = ZoneId.of("America/New_York")
        val now = instantAt(LocalDate.of(2026, 7, 12), LocalTime.of(12, 0), "America/New_York")

        val israelMode = JewishDateProvider.liturgicalDay(now, newYork, IsraelMode.ISRAEL, zone)
        val diasporaMode = JewishDateProvider.liturgicalDay(now, newYork, IsraelMode.DIASPORA, zone)

        assertTrue(israelMode.jewishCalendar.inIsrael)
        assertFalse(diasporaMode.jewishCalendar.inIsrael)
    }
}
