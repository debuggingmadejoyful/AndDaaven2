package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import tech.debuggingmadejoyful.davening.data.liturgy.LiturgyRuling
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.tefilla.Tefilla

@Composable
fun TefillaComponent(
    tefilla: Tefilla,
    listState: LazyListState,
    fontSize: Float,
    showTranslation: Boolean = true,
    translationLayout: TranslationLayout = TranslationLayout.BELOW,
    ruling: LiturgyRuling? = null
) {
    LazyColumn(
        state = listState,
        modifier = Modifier
            .fillMaxSize()
    ) {
        items(
            // Section names are not unique (and may repeat, e.g. Kaddish), so positional
            // keys are used instead of name-based keys.
            count = tefilla.sections.count(),
            itemContent = {
                TefillaSectionComponent(
                    tefilla.sections[it],
                    fontSize,
                    showTranslation,
                    translationLayout,
                    ruling
                )
            }
        )
        // Unobtrusive provenance footer — which source (and versions) this text came from.
        if (tefilla.sourceDescription != null) {
            item {
                Row(Modifier.fillMaxWidth().padding(16.dp)) {
                    Text(
                        text = tefilla.sourceDescription,
                        fontSize = 11.sp,
                        textAlign = TextAlign.Center,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
}
