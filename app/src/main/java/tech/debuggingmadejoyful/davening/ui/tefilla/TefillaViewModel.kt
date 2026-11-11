package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import tech.debuggingmadejoyful.davening.data.calendar.JewishDateProvider
import tech.debuggingmadejoyful.davening.data.liturgy.LiturgyEngine
import tech.debuggingmadejoyful.davening.data.liturgy.LiturgyRuling
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository
import tech.debuggingmadejoyful.davening.data.tefilla.Tefilla
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType
import tech.debuggingmadejoyful.davening.data.tefilla.Result

data class TefillaUiState(
    val tefilla: Tefilla? = null,
    val tefillaType: TefillaType,
    val loading: Boolean = false,
    val error: String? = null,
    /** What today's calendar says about tagged insertions; null = smart insertions off. */
    val ruling: LiturgyRuling? = null
)

class TefillaViewModel(
    private val tefillaRepository: TefillaRepository,
    jewishDateProvider: JewishDateProvider,
    preferencesRepository: PreferencesRepository,
    tefillaType: TefillaType
) : ViewModel() {
    // UI state exposed to the UI
    private val _uiState = MutableStateFlow(TefillaUiState(loading = true, tefillaType = tefillaType))
    val uiState: StateFlow<TefillaUiState> = _uiState.asStateFlow()

    init {
        getTefilla(tefillaType)
        // Re-rules whenever the liturgical day rolls over (sunset) or an Advanced
        // override changes — the text itself doesn't reload.
        viewModelScope.launch {
            combine(
                jewishDateProvider.today,
                preferencesRepository.liturgySettings
            ) { day, settings ->
                LiturgyEngine.evaluate(tefillaType, day, settings)
            }.collect { ruling ->
                _uiState.update { it.copy(ruling = ruling) }
            }
        }
    }
    private fun getTefilla(type: TefillaType) {
        _uiState.update { it.copy(loading = true) }
        viewModelScope.launch {
            val tefilla =  tefillaRepository.getTefilla(type)
            _uiState.update {
                when (tefilla) {
                    is Result.Success -> it.copy(tefilla = tefilla.data, loading = false)
                    is Result.Error -> {
                        it.copy(error = "Could not load tefilla", loading = false)
                    }
                }
            }
        }
    }

    companion object {
        fun provideFactory(
            tefillaRepository: TefillaRepository,
            jewishDateProvider: JewishDateProvider,
            preferencesRepository: PreferencesRepository,
            tefillaType: TefillaType
        ): ViewModelProvider.Factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T {
                return TefillaViewModel(
                    tefillaRepository,
                    jewishDateProvider,
                    preferencesRepository,
                    tefillaType
                ) as T
            }
        }
    }
}
