package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.fromHtml
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSectionParagraph

@Composable
fun TefillaParagraphComponent(
    paragraph: TefillaSectionParagraph,
    fontSize: Float,
    showTranslation: Boolean = true,
    translationLayout: TranslationLayout = TranslationLayout.BELOW
) {
    val hebrew = rememberTefillaText(paragraph.text, paragraph.isHtml)
    val translation = if (showTranslation && paragraph.translation != null)
        rememberTefillaText(paragraph.translation, paragraph.isHtml)
    else null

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
                    style = hebrewStyle(fontSize),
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
                style = hebrewStyle(fontSize),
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

private fun hebrewStyle(fontSize: Float) = TextStyle(
    textAlign = TextAlign.Justify,
    textDirection = TextDirection.Rtl,
    fontSize = fontSize.sp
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
