package tech.debuggingmadejoyful.davening.data.preferences

import androidx.datastore.core.DataStore
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.floatPreferencesKey
import androidx.datastore.preferences.core.preferencesOf
import androidx.datastore.preferences.core.stringPreferencesKey
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import tech.debuggingmadejoyful.davening.data.calendar.IsraelMode
import tech.debuggingmadejoyful.davening.data.liturgy.ConditionOverride
import tech.debuggingmadejoyful.davening.data.liturgy.LiturgySettings
import tech.debuggingmadejoyful.davening.data.liturgy.RainOverride
import tech.debuggingmadejoyful.davening.data.sefaria.Nusach
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition

/** Where tefilla text comes from: the bundled assets or the Sefaria library. */
enum class TextSource { BUILT_IN, SEFARIA }

/** How a translation is laid out relative to the Hebrew text. */
enum class TranslationLayout(val displayName: String) {
    BELOW("Below the Hebrew"),
    SIDE_HEBREW_RIGHT("Side by side — Hebrew right"),
    SIDE_HEBREW_LEFT("Side by side — Hebrew left")
}

/** A complete text-source choice, applied atomically via DaveningApplication.applyTextSettings. */
data class TextSettings(
    val source: TextSource,
    val translationSelector: String,
    val translationLabel: String,
    val nusach: Nusach
)

class PreferencesRepository(private val dataStore: DataStore<Preferences>) {
    private companion object {
        val DARK_LIGHT_THEME = stringPreferencesKey("dark_light_theme")
        val TEXT_SIZE = floatPreferencesKey("text_size")
        val TEXT_SOURCE = stringPreferencesKey("text_source")
        val SEFARIA_TRANSLATION = stringPreferencesKey("sefaria_translation")
        val SEFARIA_TRANSLATION_LABEL = stringPreferencesKey("sefaria_translation_label")
        val NUSACH = stringPreferencesKey("nusach")
        val SHOW_TRANSLATION = booleanPreferencesKey("show_translation")
        val TRANSLATION_LAYOUT = stringPreferencesKey("translation_layout")
        val ONBOARDING_DONE = booleanPreferencesKey("onboarding_done")
        val ISRAEL_MODE = stringPreferencesKey("israel_mode")
        val MANUAL_CITY = stringPreferencesKey("manual_city")
        val SMART_INSERTIONS = booleanPreferencesKey("smart_insertions")
        val RAIN_OVERRIDE = stringPreferencesKey("rain_override")
        // "CONDITION=SHOW;CONDITION2=HIDE" — AUTO entries are simply absent.
        val CONDITION_OVERRIDES = stringPreferencesKey("condition_overrides")

        fun parseConditionOverrides(encoded: String): Map<TefillaCondition, ConditionOverride> =
            encoded.split(';').mapNotNull { entry ->
                val (name, value) = entry.split('=').takeIf { it.size == 2 } ?: return@mapNotNull null
                val condition = TefillaCondition.entries.firstOrNull { it.name == name }
                    ?: return@mapNotNull null
                val override = ConditionOverride.entries.firstOrNull { it.name == value }
                    ?: return@mapNotNull null
                condition to override
            }.toMap()

        fun encodeConditionOverrides(overrides: Map<TefillaCondition, ConditionOverride>): String =
            overrides.filterValues { it != ConditionOverride.AUTO }
                .entries.joinToString(";") { (condition, override) -> "${condition.name}=${override.name}" }
    }

    val currentTheme: Flow<String> =
        dataStore.data.map { preferences ->
            preferences[DARK_LIGHT_THEME] ?: "AUTO"
        }

    suspend fun saveTheme(theme: String) {
        dataStore.edit { preferences ->
            preferences[DARK_LIGHT_THEME] = theme
        }
    }

    val currentTextSize: Flow<Float> =
        dataStore.data.map { preferences ->
            preferences[TEXT_SIZE] ?: 16f
        }

    suspend fun saveTextSize(textSize: Float) {
        dataStore.edit { preferences ->
            preferences[TEXT_SIZE] = textSize
        }
    }

    val textSource: Flow<TextSource> =
        dataStore.data.map { preferences ->
            TextSource.entries.firstOrNull { it.name == preferences[TEXT_SOURCE] }
                ?: TextSource.BUILT_IN
        }

    suspend fun saveTextSource(source: TextSource) {
        dataStore.edit { preferences ->
            preferences[TEXT_SOURCE] = source.name
        }
    }

    /** The Sefaria translation selector ("" = Hebrew only) and its display label. */
    val sefariaTranslation: Flow<String> =
        dataStore.data.map { preferences ->
            preferences[SEFARIA_TRANSLATION] ?: ""
        }

    val sefariaTranslationLabel: Flow<String> =
        dataStore.data.map { preferences ->
            preferences[SEFARIA_TRANSLATION_LABEL] ?: "None (Hebrew only)"
        }

    suspend fun saveSefariaTranslation(selector: String, label: String) {
        dataStore.edit { preferences ->
            preferences[SEFARIA_TRANSLATION] = selector
            preferences[SEFARIA_TRANSLATION_LABEL] = label
        }
    }

    val nusach: Flow<Nusach> =
        dataStore.data.map { preferences ->
            Nusach.entries.firstOrNull { it.name == preferences[NUSACH] } ?: Nusach.ASHKENAZ
        }

    suspend fun saveNusach(nusach: Nusach) {
        dataStore.edit { preferences ->
            preferences[NUSACH] = nusach.name
        }
    }

    val showTranslation: Flow<Boolean> =
        dataStore.data.map { preferences ->
            preferences[SHOW_TRANSLATION] ?: true
        }

    suspend fun saveShowTranslation(show: Boolean) {
        dataStore.edit { preferences ->
            preferences[SHOW_TRANSLATION] = show
        }
    }

    val translationLayout: Flow<TranslationLayout> =
        dataStore.data.map { preferences ->
            TranslationLayout.entries.firstOrNull { it.name == preferences[TRANSLATION_LAYOUT] }
                ?: TranslationLayout.BELOW
        }

    suspend fun saveTranslationLayout(layout: TranslationLayout) {
        dataStore.edit { preferences ->
            preferences[TRANSLATION_LAYOUT] = layout.name
        }
    }

    val onboardingDone: Flow<Boolean> =
        dataStore.data.map { preferences ->
            preferences[ONBOARDING_DONE] ?: false
        }

    suspend fun setOnboardingDone() {
        dataStore.edit { preferences ->
            preferences[ONBOARDING_DONE] = true
        }
    }

    /** Israel vs. diaspora liturgy mode: auto-detect from location, or pinned by the user. */
    val israelMode: Flow<IsraelMode> =
        dataStore.data.map { preferences ->
            IsraelMode.entries.firstOrNull { it.name == preferences[ISRAEL_MODE] }
                ?: IsraelMode.AUTO
        }

    suspend fun saveIsraelMode(mode: IsraelMode) {
        dataStore.edit { preferences ->
            preferences[ISRAEL_MODE] = mode.name
        }
    }

    /** CityPreset enum name for the manual-city fallback; "" = use the device location. */
    val manualCity: Flow<String> =
        dataStore.data.map { preferences ->
            preferences[MANUAL_CITY] ?: ""
        }

    suspend fun saveManualCity(cityName: String) {
        dataStore.edit { preferences ->
            preferences[MANUAL_CITY] = cityName
        }
    }

    /** The Advanced smart-insertion settings, combined for the LiturgyEngine. */
    val liturgySettings: Flow<LiturgySettings> =
        dataStore.data.map { preferences ->
            LiturgySettings(
                enabled = preferences[SMART_INSERTIONS] ?: true,
                rainOverride = RainOverride.entries.firstOrNull {
                    it.name == preferences[RAIN_OVERRIDE]
                } ?: RainOverride.AUTO,
                conditionOverrides = parseConditionOverrides(preferences[CONDITION_OVERRIDES] ?: "")
            )
        }

    suspend fun saveSmartInsertions(enabled: Boolean) {
        dataStore.edit { preferences ->
            preferences[SMART_INSERTIONS] = enabled
        }
    }

    suspend fun saveRainOverride(override: RainOverride) {
        dataStore.edit { preferences ->
            preferences[RAIN_OVERRIDE] = override.name
        }
    }

    suspend fun saveConditionOverride(condition: TefillaCondition, override: ConditionOverride) {
        dataStore.edit { preferences ->
            val current = parseConditionOverrides(preferences[CONDITION_OVERRIDES] ?: "")
            preferences[CONDITION_OVERRIDES] =
                encodeConditionOverrides(current + (condition to override))
        }
    }

}