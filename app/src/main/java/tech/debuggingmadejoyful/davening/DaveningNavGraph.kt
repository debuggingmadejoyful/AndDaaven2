package tech.debuggingmadejoyful.davening

import androidx.compose.runtime.Composable
import androidx.compose.runtime.State
import androidx.compose.ui.Modifier
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.toRoute
import kotlinx.serialization.Serializable
import tech.debuggingmadejoyful.davening.data.calendar.JewishDateProvider
import tech.debuggingmadejoyful.davening.data.calendar.LiturgicalDay
import tech.debuggingmadejoyful.davening.data.calendar.LocationRepository
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository
import tech.debuggingmadejoyful.davening.data.preferences.TextSettings
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout
import tech.debuggingmadejoyful.davening.data.sefaria.SefariaTefillaRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaRepository
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType
import tech.debuggingmadejoyful.davening.ui.home.HomeRoute
import tech.debuggingmadejoyful.davening.ui.home.HomeViewModel
import tech.debuggingmadejoyful.davening.ui.preferences.PreferencesRoute
import tech.debuggingmadejoyful.davening.ui.preferences.PreferencesViewModel
import tech.debuggingmadejoyful.davening.ui.tefilla.TefillaRoute
import tech.debuggingmadejoyful.davening.ui.tefilla.TefillaViewModel
import tech.debuggingmadejoyful.davening.ui.zmanim.ZmanimRoute
import tech.debuggingmadejoyful.davening.ui.zmanim.ZmanimViewModel

const val TEFILLA_ID = "tefillaId"

@Composable
fun DaveningNavGraph(
    tefillaRepository: TefillaRepository,
    preferencesRepository: PreferencesRepository,
    sefariaRepository: SefariaTefillaRepository,
    jewishDateProvider: JewishDateProvider,
    locationRepository: LocationRepository,
    liturgicalDay: LiturgicalDay?,
    applyTextSettings: (TextSettings) -> Unit,
    modifier: Modifier = Modifier,
    navController: NavHostController,
    openDrawer: () -> Unit = {},
    saveTextSize: (Float) -> Unit,
    textSize: Float,
    showTranslation: Boolean,
    toggleTranslation: (Boolean) -> Unit,
    translationLayout: TranslationLayout,
    startDestination: String = DaveningDestinations.HOME_ROUTE,
) {
    NavHost(
        navController = navController,
        startDestination = startDestination,
        modifier = modifier
    ) {
        composable<TefillaUri> { navBackStackEntry ->
            val tefillaUri: TefillaUri = navBackStackEntry.toRoute()
            val tefillaViewModel: TefillaViewModel = viewModel(
                factory = TefillaViewModel.provideFactory(
                    tefillaRepository = tefillaRepository,
                    jewishDateProvider = jewishDateProvider,
                    preferencesRepository = preferencesRepository,
                    tefillaType = tefillaUri.tefillaType)
                )
            TefillaRoute(
                tefillaViewModel,
                openDrawer,
                saveTextSize,
                textSize,
                showTranslation,
                toggleTranslation,
                translationLayout
            )
        }
        composable(DaveningDestinations.HOME_ROUTE) {
            val homeViewModel: HomeViewModel = viewModel(
                factory = HomeViewModel.provideFactory(navController)
            )
            HomeRoute(
                homeViewModel,
                openDrawer,
                liturgicalDay
            )
        }
        composable(DaveningDestinations.ZMANIM_ROUTE) {
            val zmanimViewModel: ZmanimViewModel = viewModel(
                factory = ZmanimViewModel.provideFactory(
                    jewishDateProvider = jewishDateProvider,
                    locationRepository = locationRepository
                )
            )
            ZmanimRoute(
                zmanimViewModel,
                openDrawer
            )
        }
        composable(DaveningDestinations.PREFERENCES_ROUTE) {
            val preferencesViewModel: PreferencesViewModel = viewModel(
                factory = PreferencesViewModel.provideFactory(
                    preferencesRepository = preferencesRepository,
                    sefariaRepository = sefariaRepository,
                    applyTextSettings = applyTextSettings
                )
            )
            PreferencesRoute(
                preferencesViewModel
            )
        }
    }
}

@Serializable
data class TefillaUri(val tefillaType: TefillaType)