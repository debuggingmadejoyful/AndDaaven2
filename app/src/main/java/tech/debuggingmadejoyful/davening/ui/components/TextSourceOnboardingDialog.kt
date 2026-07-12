package tech.debuggingmadejoyful.davening.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowDropDown
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import tech.debuggingmadejoyful.davening.data.preferences.TextSettings
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.data.sefaria.Nusach
import tech.debuggingmadejoyful.davening.data.sefaria.TranslationOption

private data class TextSourceChoice(
    val title: String,
    val description: String,
    val source: TextSource,
    val translation: TranslationOption
)

private val choices = listOf(
    TextSourceChoice(
        title = "Built-in text",
        description = "Hebrew only, Nusach Ashkenaz. Works fully offline.",
        source = TextSource.BUILT_IN,
        translation = TranslationOption.NONE
    ),
    TextSourceChoice(
        title = "Sefaria library — Hebrew",
        description = "Downloads once, then available offline.",
        source = TextSource.SEFARIA,
        translation = TranslationOption.NONE
    ),
    TextSourceChoice(
        title = "Sefaria library — Hebrew with English",
        description = "English translation with each paragraph. Downloads once, then available offline.",
        source = TextSource.SEFARIA,
        translation = TranslationOption.DEFAULT_ENGLISH
    )
)

/**
 * One-time first-launch chooser for where tefilla text comes from. Dismissing counts as
 * choosing the default (built-in) so the user is never nagged again; everything can be
 * changed later in Preferences.
 */
@Composable
fun TextSourceOnboardingDialog(
    onChosen: (TextSettings) -> Unit
) {
    var selectedIndex by remember { mutableIntStateOf(0) }
    var nusach by remember { mutableStateOf(Nusach.ASHKENAZ) }
    var isNusachExpanded by remember { mutableStateOf(false) }

    AlertDialog(
        onDismissRequest = {
            onChosen(TextSettings(TextSource.BUILT_IN, "", TranslationOption.NONE.label, Nusach.ASHKENAZ))
        },
        title = { Text("Choose your siddur text") },
        text = {
            Column(Modifier.selectableGroup()) {
                choices.forEachIndexed { index, choice ->
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .selectable(
                                selected = index == selectedIndex,
                                onClick = { selectedIndex = index },
                                role = Role.RadioButton
                            )
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        RadioButton(selected = index == selectedIndex, onClick = null)
                        Column(Modifier.padding(start = 8.dp)) {
                            Text(choice.title, style = MaterialTheme.typography.bodyLarge)
                            Text(
                                choice.description,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }
                if (choices[selectedIndex].source == TextSource.SEFARIA) {
                    Box(Modifier.padding(top = 8.dp)) {
                        Row(
                            Modifier
                                .fillMaxWidth()
                                .clickable { isNusachExpanded = true }
                                .padding(vertical = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text("Nusach", style = MaterialTheme.typography.bodyLarge)
                            Spacer(Modifier.weight(1f))
                            Text(nusach.displayName)
                            Icon(Icons.Filled.ArrowDropDown, contentDescription = "Choose nusach")
                        }
                        DropdownMenu(
                            expanded = isNusachExpanded,
                            onDismissRequest = { isNusachExpanded = false }
                        ) {
                            Nusach.entries.forEach { option ->
                                DropdownMenuItem(
                                    text = { Text(option.displayName) },
                                    onClick = { nusach = option; isNusachExpanded = false }
                                )
                            }
                        }
                    }
                }
                Text(
                    "You can change this anytime in Preferences. Sefaria texts come from the Sefaria library (sefaria.org).",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 12.dp)
                )
            }
        },
        confirmButton = {
            TextButton(onClick = {
                val choice = choices[selectedIndex]
                onChosen(
                    TextSettings(
                        source = choice.source,
                        translationSelector = choice.translation.selector,
                        translationLabel = choice.translation.label,
                        nusach = if (choice.source == TextSource.SEFARIA) nusach else Nusach.ASHKENAZ
                    )
                )
            }) {
                Text("Continue")
            }
        }
    )
}
