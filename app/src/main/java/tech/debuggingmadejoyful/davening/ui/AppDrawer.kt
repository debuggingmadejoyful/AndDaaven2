package tech.debuggingmadejoyful.davening.ui

import android.content.res.Configuration.UI_MODE_NIGHT_YES
import androidx.compose.foundation.Image
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.Column
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.DrawerState
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalDrawerSheet
import androidx.compose.material3.NavigationDrawerItem
import androidx.compose.material3.NavigationDrawerItemDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.rememberDrawerState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringArrayResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextDirection
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.platform.LocalContext
import androidx.navigation.NavDestination
import androidx.navigation.NavDestination.Companion.hasRoute
import tech.debuggingmadejoyful.davening.DaveningDestinations
import tech.debuggingmadejoyful.davening.R
import tech.debuggingmadejoyful.davening.R.array.TefillaNameEnum
import tech.debuggingmadejoyful.davening.TefillaUri
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.ui.theme.DaveningTheme
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType

@Composable
fun AppDrawer(
    drawerState: DrawerState,
    currentDestination: NavDestination?,
    modifier: Modifier = Modifier,
    currentTefilla: TefillaType? = null,
    hebrewDate: String? = null,
    textSource: TextSource = TextSource.BUILT_IN,
    navigateToHome: () -> Unit,
    navigateToTefilla: (TefillaType) -> Unit,
    navigateToZmanim: () -> Unit = {},
    navigateToPreferences: () -> Unit,
    closeDrawer: () -> Unit,
) {
    ModalDrawerSheet(
        drawerState = drawerState,
        modifier = modifier,
    ) {
        val context = LocalContext.current
        DaveningLogo(
            hebrewDate = hebrewDate,
            modifier = Modifier.padding(horizontal = 28.dp, vertical = 24.dp)
        )
        NavigationDrawerItem(
            label = { Text(stringResource(id = R.string.home_title)) },
            icon = { Icon(Icons.Filled.Home, null) },
            selected = currentDestination == null ||
                currentDestination.route == DaveningDestinations.HOME_ROUTE,
            onClick = { navigateToHome(); closeDrawer() },
            modifier = Modifier.padding(NavigationDrawerItemDefaults.ItemPadding)
        )
        val tefillaNamesHebrew = stringArrayResource(R.array.TefillaNameHebrew)
        val tefillaNamesEnum = stringArrayResource(TefillaNameEnum)

        for ((index, tefilla) in stringArrayResource(R.array.TefillaNameEnglish).withIndex()) {
            val tefillaType = TefillaType.valueOf(tefillaNamesEnum[index])
            // Fast-day Mincha exists only as built-in text (Sefaria lacks it) — offer it
            // only when the built-in source is selected; regular Mincha carries the
            // fast-day insertions (Aneinu etc.) via the liturgy conditions anyway.
            // NB: must be an `if` around the item, not a `continue` — skipping composable
            // calls with continue/break breaks Compose's group balancing at runtime.
            val hidden = tefillaType == TefillaType.MINCHA_FAST && textSource != TextSource.BUILT_IN
            if (!hidden) {
                NavigationDrawerItem(
                    label = { Row {
                        Text(tefilla)
                        Spacer(Modifier.weight(4f))
                        Text(tefillaNamesHebrew[index], style = TextStyle(textDirection = TextDirection.Rtl))
                    } },
                    selected = currentDestination?.hasRoute<TefillaUri>() == true && currentTefilla == tefillaType,
                    onClick = { navigateToTefilla(tefillaType); closeDrawer() },
                    modifier = Modifier.padding(NavigationDrawerItemDefaults.ItemPadding)
                )
            }
        }
        NavigationDrawerItem(
            label = { Text(stringResource(id = R.string.zmanim_title)) },
            icon = { Icon(Icons.Filled.DateRange, null) },
            selected = currentDestination?.route == DaveningDestinations.ZMANIM_ROUTE,
            onClick = { navigateToZmanim(); closeDrawer() },
            modifier = Modifier.padding(NavigationDrawerItemDefaults.ItemPadding)
        )
        NavigationDrawerItem(
            label = { Text(stringResource(id = R.string.preferences_title)) },
            icon = { Icon(Icons.Filled.Settings, null) },
            selected = currentDestination?.route == DaveningDestinations.PREFERENCES_ROUTE,
            onClick = { navigateToPreferences(); closeDrawer() },
            modifier = Modifier.padding(NavigationDrawerItemDefaults.ItemPadding)
        )

    }
}

@Composable
private fun DaveningLogo(modifier: Modifier = Modifier, hebrewDate: String? = null) {
    Row(modifier = modifier, verticalAlignment = Alignment.CenterVertically) {
        Image(
            painter = painterResource(
                if (isSystemInDarkTheme()) R.drawable.ic_logo_night else R.drawable.ic_logo
            ),
            contentDescription = null,
            modifier = Modifier.size(44.dp)
        )
        Spacer(Modifier.width(12.dp))
        Column {
            Text(
                stringResource(R.string.app_name),
                style = MaterialTheme.typography.titleMedium
            )
            if (hebrewDate != null) {
                // The liturgical (sunset-rolled) Hebrew date.
                Text(
                    hebrewDate,
                    style = MaterialTheme.typography.bodySmall
                        .copy(textDirection = TextDirection.Rtl),
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

@Preview("Drawer contents")
@Preview("Drawer contents (dark)", uiMode = UI_MODE_NIGHT_YES)
@Composable
fun PreviewAppDrawer() {
    DaveningTheme {
        AppDrawer(
            drawerState = rememberDrawerState(initialValue = DrawerValue.Open),
            currentDestination = null,
            navigateToHome = {},
            navigateToTefilla = {},
            navigateToPreferences = {},
            closeDrawer = { }
        )
    }
}