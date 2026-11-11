package tech.debuggingmadejoyful.davening.ui.preferences

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.debuggingmadejoyful.davening.data.calendar.IsraelMode
import tech.debuggingmadejoyful.davening.data.liturgy.ConditionOverride
import tech.debuggingmadejoyful.davening.data.liturgy.LiturgySettings
import tech.debuggingmadejoyful.davening.data.liturgy.RainOverride
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition
import tech.debuggingmadejoyful.davening.data.preferences.TextSettings
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.sefaria.Nusach
import tech.debuggingmadejoyful.davening.data.sefaria.SefariaTefillaRepository
import tech.debuggingmadejoyful.davening.data.sefaria.TranslationOption

data class PreferencesUiState(
    val currentTheme: String? = null,
    val textSource: TextSource = TextSource.BUILT_IN,
    val nusach: Nusach = Nusach.ASHKENAZ,
    val translationSelector: String = "",
    val translationLabel: String = "None (Hebrew only)",
    val showTranslation: Boolean = true,
    val translationLayout: TranslationLayout = TranslationLayout.BELOW,
    val translationOptions: List<TranslationOption>? = null,
    val translationOptionsError: Boolean = false,
    val israelMode: IsraelMode = IsraelMode.AUTO,
    /** CityPreset enum name; "" = use the device location. */
    val manualCity: String = "",
    /** Advanced smart-insertion settings (master switch + overrides). */
    val liturgySettings: LiturgySettings = LiturgySettings()
)

class PreferencesViewModel(
    private val preferencesRepository: PreferencesRepository,
    private val sefariaRepository: SefariaTefillaRepository,
    private val applyTextSettings: (TextSettings) -> Unit
): ViewModel() {
    private val _uiState = MutableStateFlow(PreferencesUiState())
    val uiState: StateFlow<PreferencesUiState> = _uiState.asStateFlow()

    // The nusach the currently loaded translation options belong to.
    private var optionsNusach: Nusach? = null

    init {
        viewModelScope.launch {
            preferencesRepository.currentTheme.collect { theme ->
                _uiState.update { it.copy(currentTheme = theme) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.textSource.collect { source ->
                _uiState.update { it.copy(textSource = source) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.nusach.collect { nusach ->
                _uiState.update { it.copy(nusach = nusach) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.sefariaTranslation.collect { selector ->
                _uiState.update { it.copy(translationSelector = selector) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.sefariaTranslationLabel.collect { label ->
                _uiState.update { it.copy(translationLabel = label) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.showTranslation.collect { show ->
                _uiState.update { it.copy(showTranslation = show) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.translationLayout.collect { layout ->
                _uiState.update { it.copy(translationLayout = layout) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.israelMode.collect { mode ->
                _uiState.update { it.copy(israelMode = mode) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.manualCity.collect { city ->
                _uiState.update { it.copy(manualCity = city) }
            }
        }
        viewModelScope.launch {
            preferencesRepository.liturgySettings.collect { settings ->
                _uiState.update { it.copy(liturgySettings = settings) }
            }
        }
    }

    fun updateTheme(theme: String) {
        viewModelScope.launch { preferencesRepository.saveTheme(theme) }
    }

    fun updateTextSource(source: TextSource) {
        val state = _uiState.value
        applyTextSettings(
            TextSettings(source, state.translationSelector, state.translationLabel, state.nusach)
        )
    }

    fun updateNusach(nusach: Nusach) {
        val state = _uiState.value
        applyTextSettings(
            TextSettings(state.textSource, state.translationSelector, state.translationLabel, nusach)
        )
    }

    fun updateTranslation(option: TranslationOption) {
        val state = _uiState.value
        applyTextSettings(
            TextSettings(TextSource.SEFARIA, option.selector, option.label, state.nusach)
        )
    }

    fun updateShowTranslation(show: Boolean) {
        viewModelScope.launch { preferencesRepository.saveShowTranslation(show) }
    }

    fun updateTranslationLayout(layout: TranslationLayout) {
        viewModelScope.launch { preferencesRepository.saveTranslationLayout(layout) }
    }

    fun updateIsraelMode(mode: IsraelMode) {
        viewModelScope.launch { preferencesRepository.saveIsraelMode(mode) }
    }

    fun updateManualCity(cityName: String) {
        viewModelScope.launch { preferencesRepository.saveManualCity(cityName) }
    }

    fun updateSmartInsertions(enabled: Boolean) {
        viewModelScope.launch { preferencesRepository.saveSmartInsertions(enabled) }
    }

    fun updateRainOverride(override: RainOverride) {
        viewModelScope.launch { preferencesRepository.saveRainOverride(override) }
    }

    fun updateConditionOverride(condition: TefillaCondition, override: ConditionOverride) {
        viewModelScope.launch { preferencesRepository.saveConditionOverride(condition, override) }
    }

    /** Fetches the translation picker's entries from Sefaria; needs a connection. */
    fun loadTranslationOptions() {
        val nusach = _uiState.value.nusach
        if (_uiState.value.translationOptions != null && optionsNusach == nusach) return
        _uiState.update { it.copy(translationOptions = null, translationOptionsError = false) }
        viewModelScope.launch {
            try {
                val options = sefariaRepository.fetchTranslationOptions(nusach)
                optionsNusach = nusach
                _uiState.update { it.copy(translationOptions = options, translationOptionsError = false) }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                _uiState.update { it.copy(translationOptionsError = true) }
            }
        }
    }

    companion object {
        fun provideFactory(
            preferencesRepository: PreferencesRepository,
            sefariaRepository: SefariaTefillaRepository,
            applyTextSettings: (TextSettings) -> Unit
        ): ViewModelProvider.Factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T {
                return PreferencesViewModel(preferencesRepository, sefariaRepository, applyTextSettings) as T
            }
        }
    }
}
