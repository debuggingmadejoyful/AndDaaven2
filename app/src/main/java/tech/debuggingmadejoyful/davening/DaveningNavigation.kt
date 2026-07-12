package tech.debuggingmadejoyful.davening

import androidx.navigation.NavController
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType

object DaveningDestinations {
    const val HOME_ROUTE = "home"
    const val PREFERENCES_ROUTE = "preferences"
}

class DaveningNavigationActions(navController: NavController) {
    val navigateToHome: () -> Unit = {
        navController.navigate(DaveningDestinations.HOME_ROUTE)
    }
    val navigateToTefilla: (TefillaType) -> Unit = {
        navController.navigate(route = TefillaUri(it))
    }
    val navigateToPreferences: () -> Unit = {
        navController.navigate(DaveningDestinations.PREFERENCES_ROUTE)
    }
}