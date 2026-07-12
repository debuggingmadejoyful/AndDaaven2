package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.compose.runtime.Composable
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout

@Composable
fun TefillaRoute(
    viewModel: TefillaViewModel,
    openDrawer: () -> Unit,
    saveTextSize: (Float) -> Unit,
    textSize: Float,
    showTranslation: Boolean,
    toggleTranslation: (Boolean) -> Unit,
    translationLayout: TranslationLayout,
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    TefillaScreen(
        uiState,
        openDrawer,
        saveTextSize,
        textSize,
        showTranslation,
        toggleTranslation,
        translationLayout
    )
}
