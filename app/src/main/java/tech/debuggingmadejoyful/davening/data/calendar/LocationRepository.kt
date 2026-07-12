package tech.debuggingmadejoyful.davening.data.calendar

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.LocationManager
import androidx.core.content.ContextCompat
import java.util.TimeZone
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.flowOn
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository

/** A resolved place used for zmanim and the sunset date-rollover. */
data class DaveningLocation(
    val description: String,
    val latitude: Double,
    val longitude: Double,
    val elevationMeters: Double,
    val timeZone: TimeZone,
    val inIsrael: Boolean
)

fun CityPreset.toLocation() = DaveningLocation(
    description = displayName,
    latitude = latitude,
    longitude = longitude,
    elevationMeters = elevationMeters,
    timeZone = TimeZone.getTimeZone(timeZoneId),
    inIsrael = inIsrael
)

class LocationRepository(
    private val context: Context,
    preferencesRepository: PreferencesRepository
) {
    // Bumped after a permission grant so `location` re-reads the device location.
    private val refreshTrigger = MutableStateFlow(0)

    /**
     * The location to compute zmanim against: the manual city preset when one is
     * chosen, otherwise the device's last known (coarse) location, otherwise null.
     * Deliberately offline and instant — it never waits for a location fix, so
     * prayer text and zmanim are never blocked on location.
     */
    val location: Flow<DaveningLocation?> =
        combine(preferencesRepository.manualCity, refreshTrigger) { cityName, _ ->
            CityPreset.entries.firstOrNull { it.name == cityName }?.toLocation()
                ?: deviceLocation()
        }.flowOn(Dispatchers.IO)

    fun refresh() {
        refreshTrigger.value++
    }

    fun hasLocationPermission(): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED

    private fun deviceLocation(): DaveningLocation? {
        if (!hasLocationPermission()) return null
        val locationManager =
            context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return null
        val last = locationManager.allProviders
            .mapNotNull { provider ->
                try {
                    locationManager.getLastKnownLocation(provider)
                } catch (e: SecurityException) {
                    null
                } catch (e: IllegalArgumentException) {
                    null
                }
            }
            .maxByOrNull { it.time } ?: return null
        return DaveningLocation(
            description = "Device location",
            latitude = last.latitude,
            longitude = last.longitude,
            // GPS altitude is unreliable (WGS84 ellipsoid) and coarse fixes have none;
            // zmanim are computed at sea level, matching common practice.
            elevationMeters = 0.0,
            timeZone = TimeZone.getDefault(),
            inIsrael = isInIsrael(last.latitude, last.longitude)
        )
    }

    companion object {
        /**
         * Rough two-box approximation of Israel — good enough to auto-pick Israel vs.
         * diaspora liturgy; the user can pin the mode in Preferences when it guesses
         * wrong near the borders. The narrower main box keeps Amman (35.93°E) out;
         * the second box covers the Golan's eastern reach.
         */
        fun isInIsrael(latitude: Double, longitude: Double): Boolean =
            (latitude in 29.45..33.35 && longitude in 34.2..35.7) ||
                (latitude in 32.6..33.35 && longitude in 35.5..35.95)
    }
}
