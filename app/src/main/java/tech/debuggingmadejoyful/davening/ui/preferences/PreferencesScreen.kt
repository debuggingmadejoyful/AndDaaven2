package tech.debuggingmadejoyful.davening.ui.preferences

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowDropDown
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import tech.debuggingmadejoyful.davening.data.calendar.CityPreset
import tech.debuggingmadejoyful.davening.data.calendar.IsraelMode
import tech.debuggingmadejoyful.davening.data.liturgy.ConditionOverride
import tech.debuggingmadejoyful.davening.data.liturgy.RainOverride
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.sefaria.Nusach
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition

@Composable
fun PreferencesScreen(
    preferencesViewModel: PreferencesViewModel
) {
    val uiState by preferencesViewModel.uiState.collectAsStateWithLifecycle()

    val currentThemeText = when (uiState.currentTheme) {
        "LIGHT" -> "Light mode"
        "DARK" -> "Dark mode"
        else -> "System/Auto"
    }

    Scaffold { innerPadding ->
        Column(
            Modifier
                .padding(innerPadding)
                .padding(16.dp)
                .verticalScroll(rememberScrollState())
        ) {
            Text("Appearance", fontSize = 20.sp)
            PreferenceDropdownRow(
                value = currentThemeText,
                options = listOf("System/Auto" to "AUTO", "Light" to "LIGHT", "Dark" to "DARK"),
                onSelected = { preferencesViewModel.updateTheme(it) }
            )

            Text("Tefilla text", fontSize = 20.sp, modifier = Modifier.padding(top = 24.dp))
            PreferenceDropdownRow(
                value = when (uiState.textSource) {
                    TextSource.BUILT_IN -> "Built-in text"
                    TextSource.SEFARIA -> "Sefaria library"
                },
                options = listOf(
                    "Built-in text" to TextSource.BUILT_IN,
                    "Sefaria library" to TextSource.SEFARIA
                ),
                onSelected = { preferencesViewModel.updateTextSource(it) }
            )

            if (uiState.textSource == TextSource.SEFARIA) {
                Text("Nusach", fontSize = 16.sp, modifier = Modifier.padding(top = 8.dp))
                PreferenceDropdownRow(
                    value = uiState.nusach.displayName,
                    options = Nusach.entries.map { it.displayName to it },
                    onSelected = { preferencesViewModel.updateNusach(it) }
                )

                Text("Translation", fontSize = 16.sp, modifier = Modifier.padding(top = 8.dp))
                TranslationDropdownRow(uiState, preferencesViewModel)

                if (uiState.translationSelector.isNotEmpty()) {
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .padding(vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Show translation")
                        Spacer(Modifier.weight(1f))
                        Switch(
                            checked = uiState.showTranslation,
                            onCheckedChange = { preferencesViewModel.updateShowTranslation(it) }
                        )
                    }

                    Text("Translation layout", fontSize = 16.sp, modifier = Modifier.padding(top = 8.dp))
                    PreferenceDropdownRow(
                        value = uiState.translationLayout.displayName,
                        options = TranslationLayout.entries.map { it.displayName to it },
                        onSelected = { preferencesViewModel.updateTranslationLayout(it) }
                    )
                }

                Text(
                    "Texts download once and are then available offline. Tefillot not on Sefaria " +
                        "(Kiddush Levana, fast-day Mincha, Megillat Esther) use the built-in " +
                        "Ashkenaz text. Powered by Sefaria (sefaria.org).",
                    fontSize = 12.sp,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 8.dp)
                )
            }

            Text("Location & calendar", fontSize = 20.sp, modifier = Modifier.padding(top = 24.dp))
            Text("Location", fontSize = 16.sp, modifier = Modifier.padding(top = 8.dp))
            PreferenceDropdownRow(
                value = CityPreset.entries.firstOrNull { it.name == uiState.manualCity }
                    ?.displayName ?: "Device location",
                options = listOf("Device location" to "") +
                    CityPreset.entries.map { it.displayName to it.name },
                onSelected = { preferencesViewModel.updateManualCity(it) }
            )
            Text("Israel / diaspora liturgy", fontSize = 16.sp, modifier = Modifier.padding(top = 8.dp))
            PreferenceDropdownRow(
                value = uiState.israelMode.displayName,
                options = IsraelMode.entries.map { it.displayName to it },
                onSelected = { preferencesViewModel.updateIsraelMode(it) }
            )
            Text(
                "Zmanim and the sunset rollover of the Hebrew date use this location. " +
                    "\"Device location\" needs the (coarse) location permission; without any " +
                    "location the Hebrew date changes at a fixed 18:00 instead of at sunset. " +
                    "Zmanim and Hebrew calendar powered by the KosherJava zmanim library " +
                    "(kosherjava.com, LGPL 2.1).",
                fontSize = 12.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(top = 8.dp)
            )

            Text("Advanced", fontSize = 20.sp, modifier = Modifier.padding(top = 24.dp))
            Row(
                Modifier
                    .fillMaxWidth()
                    .padding(vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Smart insertions")
                Spacer(Modifier.weight(1f))
                Switch(
                    checked = uiState.liturgySettings.enabled,
                    onCheckedChange = { preferencesViewModel.updateSmartInsertions(it) }
                )
            }
            Text(
                "Highlights the day-dependent insertions said today (Ya'aleh V'Yavo, " +
                    "Al HaNissim, rain texts, Tachanun…) and dims the ones that are not. " +
                    "The Israel/diaspora setting above also affects these rules.",
                fontSize = 12.sp,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )

            if (uiState.liturgySettings.enabled) {
                Text("Rain texts", fontSize = 16.sp, modifier = Modifier.padding(top = 8.dp))
                PreferenceDropdownRow(
                    value = uiState.liturgySettings.rainOverride.displayName,
                    options = RainOverride.entries.map { it.displayName to it },
                    onSelected = { preferencesViewModel.updateRainOverride(it) }
                )

                Text(
                    "Per-insertion override",
                    fontSize = 16.sp,
                    modifier = Modifier.padding(top = 8.dp)
                )
                TefillaCondition.entries.forEach { condition ->
                    ConditionOverrideRow(
                        condition = condition,
                        value = uiState.liturgySettings.conditionOverrides[condition]
                            ?: ConditionOverride.AUTO,
                        onSelected = { preferencesViewModel.updateConditionOverride(condition, it) }
                    )
                }
                Text(
                    "\"Always said\" highlights an insertion every day; \"Never said\" always " +
                        "dims it. Use these if a rule ever disagrees with your community's custom.",
                    fontSize = 12.sp,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    modifier = Modifier.padding(top = 8.dp)
                )
            }
        }
    }
}

@Composable
private fun ConditionOverrideRow(
    condition: TefillaCondition,
    value: ConditionOverride,
    onSelected: (ConditionOverride) -> Unit
) {
    var expanded by remember { mutableStateOf(false) }
    Row(
        Modifier
            .fillMaxWidth()
            .clickable { expanded = true }
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(condition.displayName, fontSize = 14.sp)
        Spacer(Modifier.weight(1f))
        Box {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    value.displayName,
                    fontSize = 14.sp,
                    color = if (value == ConditionOverride.AUTO)
                        MaterialTheme.colorScheme.onSurfaceVariant
                    else MaterialTheme.colorScheme.primary
                )
                Icon(
                    imageVector = Icons.Filled.ArrowDropDown,
                    contentDescription = "Drop down arrow"
                )
            }
            DropdownMenu(
                expanded = expanded,
                onDismissRequest = { expanded = false }
            ) {
                ConditionOverride.entries.forEach { option ->
                    DropdownMenuItem(
                        text = { Text(option.displayName) },
                        onClick = {
                            onSelected(option)
                            expanded = false
                        }
                    )
                }
            }
        }
    }
}

@Composable
private fun <T> PreferenceDropdownRow(
    value: String,
    options: List<Pair<String, T>>,
    onSelected: (T) -> Unit
) {
    var expanded by remember { mutableStateOf(false) }
    Box {
        Row(
            Modifier
                .fillMaxWidth()
                .clickable { expanded = true }
                .padding(vertical = 12.dp)
        ) {
            Text(value)
            Spacer(Modifier.weight(1f))
            Icon(
                imageVector = Icons.Filled.ArrowDropDown,
                contentDescription = "Drop down arrow"
            )
        }
        DropdownMenu(
            expanded = expanded,
            onDismissRequest = { expanded = false }
        ) {
            options.forEach { (label, option) ->
                DropdownMenuItem(
                    text = { Text(label) },
                    onClick = {
                        onSelected(option)
                        expanded = false
                    }
                )
            }
        }
    }
}

@Composable
private fun TranslationDropdownRow(
    uiState: PreferencesUiState,
    preferencesViewModel: PreferencesViewModel
) {
    var expanded by remember { mutableStateOf(false) }
    Box {
        Row(
            Modifier
                .fillMaxWidth()
                .clickable {
                    preferencesViewModel.loadTranslationOptions()
                    expanded = true
                }
                .padding(vertical = 12.dp)
        ) {
            Text(uiState.translationLabel)
            Spacer(Modifier.weight(1f))
            Icon(
                imageVector = Icons.Filled.ArrowDropDown,
                contentDescription = "Drop down arrow"
            )
        }
        DropdownMenu(
            expanded = expanded,
            onDismissRequest = { expanded = false }
        ) {
            val options = uiState.translationOptions
            when {
                options != null -> options.forEach { option ->
                    DropdownMenuItem(
                        text = { Text(option.label) },
                        onClick = {
                            preferencesViewModel.updateTranslation(option)
                            expanded = false
                        }
                    )
                }
                uiState.translationOptionsError ->
                    DropdownMenuItem(
                        text = { Text("Could not reach Sefaria — check your connection") },
                        onClick = { expanded = false }
                    )
                else ->
                    DropdownMenuItem(
                        text = { Text("Loading translations…") },
                        onClick = { }
                    )
            }
        }
    }
}
