package tech.debuggingmadejoyful.davening.ui.tefilla

import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.List
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DrawerState
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalDrawerSheet
import androidx.compose.material3.ModalNavigationDrawer
import androidx.compose.material3.NavigationDrawerItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.TopAppBarScrollBehavior
import androidx.compose.material3.TopAppBarState
import androidx.compose.material3.rememberDrawerState
import androidx.compose.material3.rememberTopAppBarState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import tech.debuggingmadejoyful.davening.R
import tech.debuggingmadejoyful.davening.data.preferences.TranslationLayout

private const val MIN_TEXT_SIZE_SP = 8f
private const val MAX_TEXT_SIZE_SP = 72f

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TefillaScreen(
    uiState: TefillaUiState,
    openDrawer: () -> Unit,
    saveTextSize: (Float) -> Unit,
    textSize: Float,
    showTranslation: Boolean,
    toggleTranslation: (Boolean) -> Unit,
    translationLayout: TranslationLayout,
) {
    val topAppBarState = rememberTopAppBarState()
    val drawerState = rememberDrawerState(DrawerValue.Closed)
    val coroutineScope = rememberCoroutineScope()
    // Keyed on textSize so the saved size is applied once it loads from DataStore.
    var zoom by remember(textSize) { mutableFloatStateOf(textSize) }
    val state = rememberTransformableState { zoomChange, _, _ ->
        zoom = (zoom * zoomChange).coerceIn(MIN_TEXT_SIZE_SP, MAX_TEXT_SIZE_SP)
    }
    // Persist once per gesture rather than on every transform frame.
    LaunchedEffect(state.isTransformInProgress) {
        if (!state.isTransformInProgress && zoom != textSize) saveTextSize(zoom)
    }


    Scaffold(
        topBar = {
            if (uiState.tefilla != null && uiState.tefilla.tefillaName.isNotEmpty())
                TefillaTopAppBar(
                    uiState.tefilla.tefillaName,
                    topAppBarState = topAppBarState,
                    openDrawer = openDrawer,
                    openSectionsDrawer = { coroutineScope.launch { drawerState.open() } },
                    hasTranslation = uiState.tefilla.sections.any { section ->
                        section.paragraphs.any { it.translation != null }
                    },
                    showTranslation = showTranslation,
                    toggleTranslation = toggleTranslation,
                )
        },
        modifier = Modifier.transformable(state)
    ) { innerPadding ->
        val listState = rememberLazyListState()
        if (uiState.tefilla == null && uiState.loading) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
                verticalArrangement = Arrangement.Center,
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                CircularProgressIndicator()
                Text(
                    "Preparing tefilla… the first Sefaria download can take a minute.",
                    modifier = Modifier.padding(16.dp)
                )
            }
        }
        if (uiState.tefilla != null)
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                ModalNavigationDrawer(
                    drawerState = drawerState,
                    drawerContent = {
                        if (uiState.tefilla.sections.isNotEmpty())
                            TefillaSectionsNavDrawer(
                                drawerState = drawerState,
                                closeDrawer = { coroutineScope.launch { drawerState.close() } },
                                sections = uiState.tefilla.sections.map { it.sectionName },
                                scrollToSection = { scrollToSection(coroutineScope, listState, it) }
                            )
                    },
                    modifier = Modifier.padding(innerPadding)
                ) {
                    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                        TefillaComponent(
                            tefilla = uiState.tefilla,
                            listState,
                            zoom,
                            showTranslation = showTranslation,
                            translationLayout = translationLayout,
                            ruling = uiState.ruling
                        )
                    }
                }
            }
    }
}

private fun scrollToSection(
    coroutineScope: CoroutineScope,
    lazyListState: LazyListState,
    index: Int
) {
    coroutineScope.launch { lazyListState.animateScrollToItem(index) }
}

@Composable
fun TefillaSectionsNavDrawer(
    drawerState: DrawerState,
    closeDrawer: () -> Unit,
    modifier: Modifier = Modifier,
    sections: List<String>,
    scrollToSection: (Int) -> Unit
) {
    ModalDrawerSheet(
        drawerState = drawerState,
        modifier = modifier,
    ) {
        LazyColumn {
            items(sections.count()) {
                NavigationDrawerItem(
                    label = { Text(sections[it]) },
                    selected = false,
                    onClick = { scrollToSection(it); closeDrawer() },
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TefillaTopAppBar(
    tefilla: String,
    modifier: Modifier = Modifier,
    topAppBarState: TopAppBarState = rememberTopAppBarState(),
    scrollBehavior: TopAppBarScrollBehavior? =
        TopAppBarDefaults.enterAlwaysScrollBehavior(topAppBarState),
    openDrawer: () -> Unit,
    openSectionsDrawer: () -> Unit,
    hasTranslation: Boolean = false,
    showTranslation: Boolean = true,
    toggleTranslation: (Boolean) -> Unit = {},
) {
    var isMenuExpanded by remember { mutableStateOf(false) }
    CenterAlignedTopAppBar(
        colors = TopAppBarDefaults.centerAlignedTopAppBarColors(
            containerColor = MaterialTheme.colorScheme.primaryContainer,
            titleContentColor = MaterialTheme.colorScheme.primary,
        ),

        title = {
            Text(tefilla)
        },
        scrollBehavior = scrollBehavior,
        modifier = modifier,
        navigationIcon = {
            IconButton(onClick = openDrawer) {
                Icon(
                    painter = painterResource(R.drawable.ic_book_glyph),
                    contentDescription = stringResource(R.string.cd_open_navigation_drawer)
                )
            }
        },
        actions = {
            if (hasTranslation) {
                IconButton(onClick = { isMenuExpanded = true }) {
                    Icon(
                        imageVector = Icons.Filled.MoreVert,
                        contentDescription = "Settings menu"
                    )
                }
                DropdownMenu(
                    expanded = isMenuExpanded,
                    onDismissRequest = { isMenuExpanded = false }
                ) {
                    DropdownMenuItem(
                        text = { Text(if (showTranslation) "Hide translation" else "Show translation") },
                        onClick = {
                            toggleTranslation(!showTranslation)
                            isMenuExpanded = false
                        }
                    )
                }
            }
            IconButton(onClick = { openSectionsDrawer() }) {
                Icon(
                    imageVector = Icons.AutoMirrored.Filled.List,
                    contentDescription = "Open sections list"
                )
            }
        },
    )
}