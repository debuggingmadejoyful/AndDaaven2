package tech.debuggingmadejoyful.davening.ui.zmanim

import android.Manifest
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextDirection
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import tech.debuggingmadejoyful.davening.R
import androidx.compose.ui.unit.dp

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ZmanimScreen(
    zmanimViewModel: ZmanimViewModel,
    openDrawer: () -> Unit
) {
    val uiState by zmanimViewModel.uiState.collectAsStateWithLifecycle()
    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) zmanimViewModel.onLocationPermissionGranted()
    }

    Scaffold(
        modifier = Modifier.fillMaxSize(),
        topBar = {
            CenterAlignedTopAppBar(
                colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
                    containerColor = MaterialTheme.colorScheme.primaryContainer,
                    titleContentColor = MaterialTheme.colorScheme.primary,
                ),
                title = { Text(stringResource(R.string.zmanim_title)) },
                navigationIcon = {
                    IconButton(onClick = openDrawer) {
                        Icon(
                            painter = painterResource(R.drawable.ic_book_glyph),
                            contentDescription = stringResource(R.string.cd_open_navigation_drawer)
                        )
                    }
                }
            )
        }
    ) { innerPadding ->
        val day = uiState.day
        Column(
            Modifier
                .padding(innerPadding)
                .padding(16.dp)
                .verticalScroll(rememberScrollState())
        ) {
            if (day == null) {
                Text("Loading…")
                return@Column
            }

            // Liturgical (sunset-rolled) Hebrew date.
            Text(
                day.hebrewDate,
                style = MaterialTheme.typography.headlineMedium.copy(textDirection = TextDirection.Rtl),
                modifier = Modifier.fillMaxWidth()
            )
            Text(day.englishDate, style = MaterialTheme.typography.titleMedium)
            Text(uiState.civilDate, color = MaterialTheme.colorScheme.onSurfaceVariant)
            if (day.parsha.isNotEmpty()) {
                Text(
                    "Parashat ${day.parsha}",
                    style = MaterialTheme.typography.titleSmall,
                    modifier = Modifier.padding(top = 4.dp)
                )
            }
            Text(
                (day.location?.description ?: "No location") +
                    " · " + (if (day.inIsrael) "Israel" else "Diaspora"),
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                style = MaterialTheme.typography.bodySmall,
                modifier = Modifier.padding(top = 4.dp)
            )

            if (day.location == null) {
                Card(
                    colors = CardDefaults.cardColors(
                        containerColor = MaterialTheme.colorScheme.secondaryContainer
                    ),
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 16.dp)
                ) {
                    Column(Modifier.padding(12.dp)) {
                        Text(
                            "Without a location, zmanim can't be shown and the Hebrew date " +
                                "changes at a fixed 18:00 instead of at sunset.",
                            style = MaterialTheme.typography.bodyMedium
                        )
                        Row {
                            if (!uiState.hasLocationPermission) {
                                TextButton(onClick = {
                                    permissionLauncher.launch(Manifest.permission.ACCESS_COARSE_LOCATION)
                                }) { Text("Use my location") }
                                Spacer(Modifier.width(8.dp))
                            }
                            Text(
                                "Or choose a city in Preferences.",
                                style = MaterialTheme.typography.bodySmall,
                                modifier = Modifier.align(Alignment.CenterVertically)
                            )
                        }
                    }
                }
            }

            if (uiState.zmanim.isNotEmpty()) {
                HorizontalDivider(Modifier.padding(vertical = 16.dp))
                uiState.zmanim.forEach { zman ->
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .padding(vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Column(Modifier.weight(1f)) {
                            Text(zman.name)
                            Text(
                                zman.hebrewName,
                                style = MaterialTheme.typography.bodySmall
                                    .copy(textDirection = TextDirection.Rtl),
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        Text(zman.time, style = MaterialTheme.typography.titleMedium)
                    }
                }
            }
        }
    }
}
