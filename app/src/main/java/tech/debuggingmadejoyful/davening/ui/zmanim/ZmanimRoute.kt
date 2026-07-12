package tech.debuggingmadejoyful.davening.ui.zmanim

import androidx.compose.runtime.Composable

@Composable
fun ZmanimRoute(
    zmanimViewModel: ZmanimViewModel,
    openDrawer: () -> Unit
) {
    ZmanimScreen(
        zmanimViewModel,
        openDrawer
    )
}
