package tech.debuggingmadejoyful.davening

import androidx.navigation.NavController
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavOptionsBuilder
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType

object DaveningDestinations {
    const val HOME_ROUTE = "home"
    const val PREFERENCES_ROUTE = "preferences"
    const val ZMANIM_ROUTE = "zmanim"
}

class DaveningNavigationActions(navController: NavController) {
    // Pop back to Home before each top-level destination so drawer navigation
    // does not grow the back stack; saved state keeps e.g. scroll positions.
    private val topLevelNavOptions: NavOptionsBuilder.() -> Unit = {
        popUpTo(navController.graph.findStartDestination().id) { saveState = true }
        launchSingleTop = true
        restoreState = true
    }
    val navigateToHome: () -> Unit = {
        navController.navigate(DaveningDestinations.HOME_ROUTE, topLevelNavOptions)
    }
    val navigateToTefilla: (TefillaType) -> Unit = {
        navController.navigate(route = TefillaUri(it)) {
            popUpTo(navController.graph.findStartDestination().id) { saveState = true }
            launchSingleTop = true
            // No restoreState here: every tefilla shares the TefillaUri destination, so
            // restoring its saved state would resurrect the previous tefilla's arguments
            // and drawer navigation between tefillot would silently do nothing.
        }
    }
    val navigateToPreferences: () -> Unit = {
        navController.navigate(DaveningDestinations.PREFERENCES_ROUTE, topLevelNavOptions)
    }
    val navigateToZmanim: () -> Unit = {
        navController.navigate(DaveningDestinations.ZMANIM_ROUTE, topLevelNavOptions)
    }
}