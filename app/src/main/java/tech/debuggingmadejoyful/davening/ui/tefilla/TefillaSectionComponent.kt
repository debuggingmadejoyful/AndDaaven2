package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.KeyboardArrowUp
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import tech.debuggingmadejoyful.davening.data.liturgy.LiturgyRuling
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSection

@Composable
fun TefillaSectionComponent(
    section: TefillaSection,
    fontSize: Float,
    showTranslation: Boolean = true,
    translationLayout: TranslationLayout = TranslationLayout.BELOW,
    ruling: LiturgyRuling? = null
) {
    val sectionDecoration = section.condition?.let { condition ->
        ruling?.saidToday?.get(condition)?.let { said ->
            ConditionDecoration(saidToday = said, label = condition.displayName, emphasized = false)
        }
    }
    // A "not said today" section collapses to its header; tapping toggles the text.
    val collapsible = sectionDecoration?.saidToday == false
    var expanded by rememberSaveable { mutableStateOf(false) }
    val collapsed = collapsible && !expanded
    Column(
        if (collapsible) Modifier.clickable { expanded = !expanded } else Modifier
    ) {
        Row(
            Modifier.alpha(if (collapsible) DIMMED_ALPHA else 1f),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Spacer(Modifier.weight(1f))
            if (collapsible) {
                Icon(
                    imageVector = if (expanded) Icons.Filled.KeyboardArrowUp
                    else Icons.Filled.KeyboardArrowDown,
                    contentDescription = if (expanded) "Collapse section" else "Expand section"
                )
            }
            Text(
                text = section.sectionName,
                textDecoration = TextDecoration.Underline,
                style = TextStyle(
                    textAlign = TextAlign.Justify,
                    textDirection = TextDirection.Rtl,
                    fontSize = fontSize.sp
                ),
                modifier = Modifier.padding(8.dp)
            )
        }
        if (sectionDecoration != null) {
            ConditionChip(sectionDecoration)
        }
        if (!collapsed && section.condition == TefillaCondition.OMER && ruling?.omerCount != null) {
            OmerCountRow(ruling.omerCount, ruling.omerCountHebrew)
        }
    }
    if (!collapsed) section.paragraphs.forEach { paragraph ->
        // A paragraph's own condition wins over its section's.
        val condition = paragraph.condition ?: section.condition
        val said = condition?.let { ruling?.saidToday?.get(it) }
        val decoration = if (condition != null && said != null) {
            ConditionDecoration(
                saidToday = said,
                label = condition.displayName,
                emphasized = said && ruling?.recentlySwitched?.contains(condition) == true,
                // The section header's chip already covers inherited conditions — a
                // paragraph repeats the chip only when its condition differs.
                showChip = condition != section.condition
            )
        } else null
        TefillaParagraphComponent(paragraph, fontSize, showTranslation, translationLayout, decoration)
    }
}

/** "Today's count" banner at the top of a Sefirat HaOmer section, during the Omer. */
@Composable
private fun OmerCountRow(omerCount: Int, omerCountHebrew: String?) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(horizontal = 8.dp, vertical = 4.dp)
            .background(
                MaterialTheme.colorScheme.secondaryContainer,
                RoundedCornerShape(8.dp)
            )
            .padding(horizontal = 12.dp, vertical = 8.dp)
    ) {
        Text(
            text = buildString {
                append("Today is day $omerCount of the Omer")
                if (omerCountHebrew != null) append(" · ").append(omerCountHebrew)
            },
            fontSize = 14.sp,
            fontWeight = FontWeight.Bold,
            color = MaterialTheme.colorScheme.onSecondaryContainer
        )
    }
}
