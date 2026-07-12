package tech.debuggingmadejoyful.davening

import android.app.Application
import android.content.Context
import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import tech.debuggingmadejoyful.davening.data.calendar.JewishDateProvider
import tech.debuggingmadejoyful.davening.data.calendar.LocationRepository
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository
import tech.debuggingmadejoyful.davening.data.preferences.TextSettings
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.data.sefaria.SefariaTefillaRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaRepositoryImpl
import tech.debuggingmadejoyful.davening.data.tefilla.TextSourceTefillaRepository

private val Context.dataStore: DataStore<Preferences> by preferencesDataStore(
    name = "preferences"
)

class DaveningApplication  : Application(){
    companion object {
        const val DAVENING_APP_URI = "https://app.debuggingmadejoyful.tech/davening"
    }
    // Outlives any screen; used for Sefaria downloads kicked off from settings changes.
    private val applicationScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    lateinit var tefillaRepository: TefillaRepository
    lateinit var preferencesRepository: PreferencesRepository
    lateinit var sefariaRepository: SefariaTefillaRepository
    lateinit var locationRepository: LocationRepository
    lateinit var jewishDateProvider: JewishDateProvider
    override fun onCreate() {
        super.onCreate()
        preferencesRepository = PreferencesRepository(dataStore)
        sefariaRepository = SefariaTefillaRepository(this)
        tefillaRepository = TextSourceTefillaRepository(
            builtIn = TefillaRepositoryImpl(this),
            sefaria = sefariaRepository,
            preferences = preferencesRepository
        )
        locationRepository = LocationRepository(this, preferencesRepository)
        jewishDateProvider = JewishDateProvider(locationRepository, preferencesRepository)
    }

    /**
     * Persists the text-source choice and, for Sefaria, prefetches all available
     * tefillot so they are readable offline afterwards. The download publishes
     * progress on SefariaTefillaRepository.progress, which the UI blocks on.
     */
    fun applyTextSettings(settings: TextSettings) {
        applicationScope.launch {
            preferencesRepository.saveTextSource(settings.source)
            preferencesRepository.saveSefariaTranslation(settings.translationSelector, settings.translationLabel)
            preferencesRepository.saveNusach(settings.nusach)
            if (settings.source == TextSource.SEFARIA) {
                sefariaRepository.prefetchAll(settings.translationSelector, settings.nusach)
            }
        }
    }
}
