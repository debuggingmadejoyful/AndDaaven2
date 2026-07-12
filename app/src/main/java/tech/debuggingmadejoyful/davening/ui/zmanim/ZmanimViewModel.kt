package tech.debuggingmadejoyful.davening.ui.zmanim

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import com.kosherjava.zmanim.ComplexZmanimCalendar
import java.time.Clock
import java.time.Instant
import java.time.format.DateTimeFormatter
import java.util.Date
import java.util.GregorianCalendar
import java.util.Locale
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import tech.debuggingmadejoyful.davening.data.calendar.DaveningLocation
import tech.debuggingmadejoyful.davening.data.calendar.JewishDateProvider
import tech.debuggingmadejoyful.davening.data.calendar.LiturgicalDay
import tech.debuggingmadejoyful.davening.data.calendar.LocationRepository

/** One row of the zmanim table. */
data class ZmanEntry(val name: String, val hebrewName: String, val time: String)

data class ZmanimUiState(
    val day: LiturgicalDay? = null,
    /** Civil date the zmanim below are for, e.g. "Sunday, 12 July 2026". */
    val civilDate: String = "",
    /** Empty when there is no location to compute against. */
    val zmanim: List<ZmanEntry> = emptyList(),
    val hasLocationPermission: Boolean = false
)

class ZmanimViewModel(
    jewishDateProvider: JewishDateProvider,
    private val locationRepository: LocationRepository,
    private val clock: Clock = Clock.systemDefaultZone()
) : ViewModel() {

    // WhileSubscribed restarts the upstream when the screen comes back, so the
    // civil date / zmanim are re-sampled on every re-entry; while on screen, the
    // provider re-emits at sunset and at civil midnight, keeping the table fresh.
    val uiState: StateFlow<ZmanimUiState> = jewishDateProvider.today
        .map { day -> uiStateFor(day) }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), ZmanimUiState())

    private fun uiStateFor(day: LiturgicalDay): ZmanimUiState {
        val now = clock.instant()
        val zone = day.location?.timeZone?.toZoneId() ?: clock.zone
        return ZmanimUiState(
            day = day,
            civilDate = now.atZone(zone).format(
                DateTimeFormatter.ofPattern("EEEE, d MMMM yyyy", Locale.ENGLISH)
            ),
            zmanim = day.location?.let { zmanimFor(it, now) } ?: emptyList(),
            hasLocationPermission = locationRepository.hasLocationPermission()
        )
    }

    /** Re-resolves the device location after the user grants the permission. */
    fun onLocationPermissionGranted() = locationRepository.refresh()

    /** Today's (civil-day) zmanim at [location], formatted in its own timezone. */
    private fun zmanimFor(location: DaveningLocation, now: Instant): List<ZmanEntry> {
        val zone = location.timeZone.toZoneId()
        val date = now.atZone(zone).toLocalDate()
        val calendar = ComplexZmanimCalendar(JewishDateProvider.geoLocation(location))
        calendar.calendar = GregorianCalendar.from(date.atStartOfDay(zone))
        val timeFormat = DateTimeFormatter.ofPattern("HH:mm")
        // Null zmanim (sun never reaches the angle at extreme latitudes) render as an em dash.
        fun Date?.hhmm(): String =
            this?.toInstant()?.atZone(zone)?.format(timeFormat) ?: "—"
        return listOf(
            ZmanEntry("Alos hashachar", "עלות השחר", calendar.alosHashachar.hhmm()),
            ZmanEntry("Misheyakir", "משיכיר", calendar.misheyakir11Point5Degrees.hhmm()),
            ZmanEntry("Sunrise (netz)", "הנץ החמה", calendar.sunrise.hhmm()),
            ZmanEntry("Latest Shema (MGA)", "סוף זמן ק״ש מג״א", calendar.sofZmanShmaMGA.hhmm()),
            ZmanEntry("Latest Shema (GRA)", "סוף זמן ק״ש גר״א", calendar.sofZmanShmaGRA.hhmm()),
            ZmanEntry("Latest Tefilla (GRA)", "סוף זמן תפילה", calendar.sofZmanTfilaGRA.hhmm()),
            ZmanEntry("Chatzos", "חצות", calendar.chatzos.hhmm()),
            ZmanEntry("Mincha gedola", "מנחה גדולה", calendar.minchaGedola.hhmm()),
            ZmanEntry("Mincha ketana", "מנחה קטנה", calendar.minchaKetana.hhmm()),
            ZmanEntry("Plag hamincha", "פלג המנחה", calendar.plagHamincha.hhmm()),
            ZmanEntry("Sunset (shkia)", "שקיעה", calendar.sunset.hhmm()),
            ZmanEntry("Tzeis hakochavim", "צאת הכוכבים", calendar.tzais.hhmm()),
            ZmanEntry("Tzeis (72 min)", "צאת (ע״ב דקות)", calendar.tzais72.hhmm())
        )
    }

    companion object {
        fun provideFactory(
            jewishDateProvider: JewishDateProvider,
            locationRepository: LocationRepository
        ): ViewModelProvider.Factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T {
                return ZmanimViewModel(jewishDateProvider, locationRepository) as T
            }
        }
    }
}
