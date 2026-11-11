package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.fromHtml
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSectionParagraph

/** Opacity used for "not said today" content. */
internal const val DIMMED_ALPHA = 0.45f

/** How a day-dependent paragraph/section should be decorated for today. */
data class ConditionDecoration(
    val saidToday: Boolean,
    val label: String,
    /** Rain text within 30 days of its seasonal switch — rendered bold. */
    val emphasized: Boolean,
    /** False when the section header's chip already announces this condition. */
    val showChip: Boolean = true
)

@Composable
fun TefillaParagraphComponent(
    paragraph: TefillaSectionParagraph,
    fontSize: Float,
    showTranslation: Boolean = true,
    translationLayout: TranslationLayout = TranslationLayout.BELOW,
    decoration: ConditionDecoration? = null
) {
    val hebrew = rememberTefillaText(paragraph.text, paragraph.isHtml)
    val translation = if (showTranslation && paragraph.translation != null)
        rememberTefillaText(paragraph.translation, paragraph.isHtml)
    else null
    val hebrewWeight = if (decoration?.emphasized == true) FontWeight.Bold else null

    val containerModifier = when {
        decoration == null -> Modifier.fillMaxWidth()
        decoration.saidToday -> Modifier
            .fillMaxWidth()
            .padding(horizontal = 4.dp, vertical = 2.dp)
            .background(
                MaterialTheme.colorScheme.secondaryContainer.copy(alpha = 0.35f),
                RoundedCornerShape(8.dp)
            )
        else -> Modifier
            .fillMaxWidth()
            .alpha(DIMMED_ALPHA)
    }
    Column(containerModifier) {
        if (decoration != null && decoration.showChip) ConditionChip(decoration)
        if (translation != null && translationLayout != TranslationLayout.BELOW) {
            // Side by side: two equal columns. This tree is inside an Ltr provider, so the
            // first Row child is the left column.
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(PaddingValues(horizontal = 8.dp))
            ) {
                val hebrewText: @Composable () -> Unit = {
                    Text(
                        text = hebrew,
                        style = hebrewStyle(fontSize, hebrewWeight),
                        modifier = Modifier
                            .weight(1f)
                            .padding(PaddingValues(bottom = 2.dp))
                    )
                }
                val translationText: @Composable () -> Unit = {
                    Text(
                        text = translation,
                        style = translationStyle(fontSize),
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier
                            .weight(1f)
                            .padding(PaddingValues(bottom = 2.dp))
                    )
                }
                if (translationLayout == TranslationLayout.SIDE_HEBREW_RIGHT) {
                    translationText(); Spacer(Modifier.width(12.dp)); hebrewText()
                } else {
                    hebrewText(); Spacer(Modifier.width(12.dp)); translationText()
                }
            }
        } else {
            Row(modifier = Modifier.padding(PaddingValues(horizontal = 8.dp))) {
                Spacer(Modifier.weight(1f))
                Text(
                    text = hebrew,
                    style = hebrewStyle(fontSize, hebrewWeight),
                    modifier = Modifier.padding(PaddingValues(bottom = 2.dp))
                )
            }
            if (translation != null) {
                Row(modifier = Modifier.padding(PaddingValues(horizontal = 8.dp))) {
                    Text(
                        text = translation,
                        style = translationStyle(fontSize),
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        modifier = Modifier.padding(PaddingValues(bottom = 4.dp))
                    )
                    Spacer(Modifier.weight(1f))
                }
            }
        }
    }
}

/** Small "said / not said today" label above a day-dependent paragraph or section. */
@Composable
internal fun ConditionChip(decoration: ConditionDecoration) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp)
    ) {
        Spacer(Modifier.weight(1f))
        Text(
            text = if (decoration.saidToday) "✓ ${decoration.label} — said today"
            else "${decoration.label} — not said today",
            fontSize = 11.sp,
            color = if (decoration.saidToday) MaterialTheme.colorScheme.primary
            else MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}

private fun hebrewStyle(fontSize: Float, fontWeight: FontWeight? = null) = TextStyle(
    textAlign = TextAlign.Justify,
    textDirection = TextDirection.Rtl,
    fontSize = fontSize.sp,
    fontWeight = fontWeight
)

private fun translationStyle(fontSize: Float) = TextStyle(
    textAlign = TextAlign.Start,
    textDirection = TextDirection.Ltr,
    fontSize = (fontSize * 0.75f).sp
)

@Composable
private fun rememberTefillaText(text: String, isHtml: Boolean): AnnotatedString =
    remember(text, isHtml) {
        if (isHtml) AnnotatedString.fromHtml(text) else AnnotatedString(text)
    }
