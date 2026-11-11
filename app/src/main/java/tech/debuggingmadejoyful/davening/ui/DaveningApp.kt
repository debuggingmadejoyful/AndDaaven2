package tech.debuggingmadejoyful.davening.ui

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Row
import androidx.compose.material3.DrawerState
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalNavigationDrawer
import androidx.compose.material3.rememberDrawerState
import androidx.compose.material3.windowsizeclass.WindowWidthSizeClass
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.navigation.NavDestination.Companion.hasRoute
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import androidx.navigation.toRoute
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import tech.debuggingmadejoyful.davening.DaveningNavGraph
import tech.debuggingmadejoyful.davening.DaveningNavigationActions
import tech.debuggingmadejoyful.davening.TefillaUri
import tech.debuggingmadejoyful.davening.data.calendar.JewishDateProvider
import tech.debuggingmadejoyful.davening.data.calendar.LiturgicalDay
import tech.debuggingmadejoyful.davening.data.calendar.LocationRepository
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository
import tech.debuggingmadejoyful.davening.data.preferences.TextSettings
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.sefaria.SefariaTefillaRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaRepository
import tech.debuggingmadejoyful.davening.ui.components.SefariaDownloadDialog
import tech.debuggingmadejoyful.davening.ui.components.TextSourceOnboardingDialog
import tech.debuggingmadejoyful.davening.ui.theme.DaveningTheme

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun  DaveningApp (
    tefillaRepository: TefillaRepository,
    preferencesRepository: PreferencesRepository,
    sefariaRepository: SefariaTefillaRepository,
    jewishDateProvider: JewishDateProvider,
    locationRepository: LocationRepository,
    applyTextSettings: (TextSettings) -> Unit
) {
    val darkMode by preferencesRepository.currentTheme.collectAsStateWithLifecycle("AUTO")
    val isDarkMode = when (darkMode) {
        "DARK" -> true
        "LIGHT" -> false
        else -> isSystemInDarkTheme()
    }
    DaveningTheme(darkTheme = isDarkMode) {
        val navController = rememberNavController()
        val navigationActions = remember(navController) {
            DaveningNavigationActions(navController)
        }

        val coroutineScope = rememberCoroutineScope()

        val navBackStackEntry by navController.currentBackStackEntryAsState()
        val currentDestination = navBackStackEntry?.destination
        val currentTefilla =
            if (currentDestination?.hasRoute<TefillaUri>() == true)
                navBackStackEntry?.toRoute<TefillaUri>()?.tefillaType
            else null
        val isExpandedScreen = true
        val sizeAwareDrawerState = rememberSizeAwareDrawerState(isExpandedScreen)

        // The sunset-rolled liturgical "today" — shown in the drawer header and on
        // Home, and re-emitted automatically when the date rolls over at shkia.
        val liturgicalDay by jewishDateProvider.today
            .collectAsStateWithLifecycle<LiturgicalDay?>(initialValue = null)

        // The drawer offers fast-day Mincha only for the built-in source.
        val textSource by preferencesRepository.textSource
            .collectAsStateWithLifecycle(TextSource.BUILT_IN)

        ModalNavigationDrawer(
            drawerContent = {
                AppDrawer(
                    drawerState = sizeAwareDrawerState,
                    currentDestination = currentDestination,
                    currentTefilla = currentTefilla,
                    hebrewDate = liturgicalDay?.hebrewDate,
                    textSource = textSource,
                    navigateToHome = navigationActions.navigateToHome,
                    navigateToTefilla = navigationActions.navigateToTefilla,
                    navigateToZmanim = navigationActions.navigateToZmanim,
                    navigateToPreferences = navigationActions.navigateToPreferences,
                    closeDrawer = { coroutineScope.launch { sizeAwareDrawerState.close() } }
                )
            },
            drawerState = sizeAwareDrawerState
        ) {
            Row {
                DaveningNavGraph(
                    tefillaRepository = tefillaRepository,
                    preferencesRepository = preferencesRepository,
                    sefariaRepository = sefariaRepository,
                    jewishDateProvider = jewishDateProvider,
                    locationRepository = locationRepository,
                    liturgicalDay = liturgicalDay,
                    applyTextSettings = applyTextSettings,
                    navController = navController,
                    openDrawer = { coroutineScope.launch { sizeAwareDrawerState.open() } },
                    saveTextSize = { saveTextSize(coroutineScope, preferencesRepository, it) },
                    textSize = preferencesRepository.currentTextSize.collectAsStateWithLifecycle(16f).value,
                    showTranslation = preferencesRepository.showTranslation
                        .collectAsStateWithLifecycle(true).value,
                    toggleTranslation = { show ->
                        coroutineScope.launch { preferencesRepository.saveShowTranslation(show) }
                    },
                    translationLayout = preferencesRepository.translationLayout
                        .collectAsStateWithLifecycle(TranslationLayout.BELOW).value
                )
            }
        }

        // First launch only: a quick chooser for where tefilla text comes from.
        // Initial null (DataStore not read yet) renders nothing to avoid a flash.
        val onboardingDone by preferencesRepository.onboardingDone
            .collectAsStateWithLifecycle<Boolean?>(initialValue = null)
        if (onboardingDone == false) {
            TextSourceOnboardingDialog { settings ->
                applyTextSettings(settings)
                coroutineScope.launch { preferencesRepository.setOnboardingDone() }
            }
        }

        // Blocks the whole UI while Sefaria texts download, with live progress.
        val downloadProgress by sefariaRepository.progress.collectAsStateWithLifecycle()
        downloadProgress?.let { SefariaDownloadDialog(it) }
    }
}

private fun saveTextSize(coroutineScope: CoroutineScope, preferencesRepository: PreferencesRepository, textSize: Float) {
    coroutineScope.launch { preferencesRepository.saveTextSize(textSize)  }
}

/**
 * Determine the drawer state to pass to the modal drawer.
 */
@Composable
private fun rememberSizeAwareDrawerState(isExpandedScreen: Boolean): DrawerState {
    val drawerState = rememberDrawerState(DrawerValue.Open)

    return if (!isExpandedScreen) {
        // If we want to allow showing the drawer, we use a real, remembered drawer
        // state defined above
        drawerState
    } else {
        // If we don't want to allow the drawer to be shown, we provide a drawer state
        // that is locked closed. This is intentionally not remembered, because we
        // don't want to keep track of any changes and always keep it closed
        DrawerState(DrawerValue.Closed)
    }
}