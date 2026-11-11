package tech.debuggingmadejoyful.davening.data.sefaria

import android.content.Context
import android.util.Log
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import tech.debuggingmadejoyful.davening.data.liturgy.SefariaConditionTagger
import tech.debuggingmadejoyful.davening.data.tefilla.Result
import tech.debuggingmadejoyful.davening.data.tefilla.Tefilla
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSection
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSectionParagraph
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaType
import java.io.File
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicInteger

/**
 * Downloads tefillot from the Sefaria library and caches them on disk, so after the
 * one-time download everything works offline. A cached tefilla is keyed to the nusach
 * and translation it was downloaded with; changing either re-downloads. Ongoing
 * downloads are published on [progress] for the blocking progress dialog.
 */
class SefariaTefillaRepository(
    context: Context,
    private val api: SefariaApi = SefariaApi()
) {
    private val cacheDir = File(context.filesDir, "sefaria")
    private val json = Json { ignoreUnknownKeys = true }

    // Serializes downloads per tefilla so the background prefetch and an on-demand
    // load never download (and write the same cache file) concurrently.
    private val downloadLocks = ConcurrentHashMap<TefillaType, Mutex>()

    private val _progress = MutableStateFlow<SefariaDownloadProgress?>(null)

    /** Non-null while a download is running; the UI blocks on it. */
    val progress: StateFlow<SefariaDownloadProgress?> = _progress.asStateFlow()

    /** Loads from cache, downloading first if the cache is missing or stale. */
    suspend fun getTefilla(type: TefillaType, translationSelector: String, nusach: Nusach): Result<Tefilla> {
        val result = load(type, translationSelector, nusach, tefillaIndex = 1, tefillaCount = 1)
        _progress.value = null
        return result
    }

    /** Downloads every tefilla Sefaria offers, skipping ones already cached. Errors are swallowed. */
    suspend fun prefetchAll(translationSelector: String, nusach: Nusach) {
        val types = TefillaType.entries.filter { sefariaRefs(it, nusach) != null }
        try {
            types.forEachIndexed { index, type ->
                load(type, translationSelector, nusach, index + 1, types.size)
            }
        } finally {
            _progress.value = null
        }
    }

    private suspend fun load(
        type: TefillaType,
        translationSelector: String,
        nusach: Nusach,
        tefillaIndex: Int,
        tefillaCount: Int
    ): Result<Tefilla> = withContext(Dispatchers.IO) {
        try {
            downloadLocks.getOrPut(type) { Mutex() }.withLock {
                val cached = readCache(type)?.takeIf {
                    it.translationSelector == translationSelector && it.nusach == nusach.name
                }
                val tefilla = cached
                    ?: download(type, translationSelector, nusach, tefillaIndex, tefillaCount)
                Result.Success(tefilla.toTefilla(nusach))
            }
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "Sefaria load failed for $type", e)
            Result.Error(e)
        }
    }

    /** Translations offered to the user, filtered to redistributable licenses. */
    suspend fun fetchTranslationOptions(nusach: Nusach): List<TranslationOption> = withContext(Dispatchers.IO) {
        val specific = api.fetchVersions(nusach.siddurTitle)
            .filter { !it.isSource && it.languageFamilyName.isNotEmpty() && it.languageFamilyName != "hebrew" }
            .filter { SefariaApi.isPermissiveLicense(it.license) }
            .map { version ->
                val language = version.languageFamilyName.replaceFirstChar { it.uppercase() }
                val title = version.shortVersionTitle.ifEmpty { version.versionTitle }
                TranslationOption(
                    selector = "${version.languageFamilyName}|${version.versionTitle}",
                    label = "$language — $title"
                )
            }
        listOf(TranslationOption.NONE, TranslationOption.DEFAULT_ENGLISH) + specific
    }

    private suspend fun download(
        type: TefillaType,
        translationSelector: String,
        nusach: Nusach,
        tefillaIndex: Int,
        tefillaCount: Int
    ): CachedTefilla {
        val refs = requireNotNull(sefariaRefs(type, nusach)) { "$type is not available on Sefaria" }
        val root = api.fetchIndex(nusach.siddurTitle)
        val leaves = refs.flatMap { ref ->
            val node = SefariaApi.findNode(root, ref)
                ?: throw IllegalStateException("Sefaria index has no node for $ref")
            SefariaApi.collectLeafRefs(node, ref)
        }
        val name = displayName(type)
        val done = AtomicInteger(0)
        _progress.value = SefariaDownloadProgress(name, 0, leaves.size, tefillaIndex, tefillaCount)
        val semaphore = Semaphore(DOWNLOAD_CONCURRENCY)
        val texts = coroutineScope {
            leaves.map { leaf ->
                async {
                    semaphore.withPermit {
                        try {
                            leaf to api.fetchLeafText(leaf.ref, translationSelector)
                        } catch (e: SefariaHttpException) {
                            // Some index leaves have no text on Sefaria (HTTP 404) — skip
                            // them; anything else (rate limit, server error) fails the download.
                            if (e.code == 404) null else throw e
                        } finally {
                            _progress.value = SefariaDownloadProgress(
                                name, done.incrementAndGet(), leaves.size, tefillaIndex, tefillaCount
                            )
                        }
                    }
                }
            }.awaitAll().filterNotNull()
        }
        val sections = texts.mapNotNull { (leaf, text) ->
            val paragraphs = text.hebrew
                .mapIndexed { i, hebrew -> CachedParagraph(hebrew, text.translation[i]) }
                .filter { it.text.isNotBlank() }
            if (paragraphs.isEmpty()) null
            else CachedSection(name = leaf.heTitle.ifEmpty { leaf.title }, paragraphs = paragraphs)
        }
        val tefilla = CachedTefilla(
            tefillaName = name,
            translationSelector = translationSelector,
            nusach = nusach.name,
            hebrewVersionTitle = texts.firstNotNullOfOrNull {
                it.second.hebrewVersionTitle.ifEmpty { null }
            } ?: "",
            translationVersionTitle = texts.firstNotNullOfOrNull { it.second.translationVersionTitle },
            sections = sections
        )
        writeCache(type, tefilla)
        return tefilla
    }

    private fun readCache(type: TefillaType): CachedTefilla? {
        val file = File(cacheDir, "${type.name}.json")
        if (!file.exists()) return null
        return try {
            json.decodeFromString<CachedTefilla>(file.readText())
        } catch (e: Exception) {
            file.delete()
            null
        }
    }

    private fun writeCache(type: TefillaType, tefilla: CachedTefilla) {
        cacheDir.mkdirs()
        val file = File(cacheDir, "${type.name}.json")
        val temp = File(cacheDir, "${type.name}.json.tmp")
        temp.writeText(json.encodeToString(CachedTefilla.serializer(), tefilla))
        if (!temp.renameTo(file)) {
            file.delete()
            temp.renameTo(file)
        }
    }

    companion object {
        private const val TAG = "SefariaRepository"
        private const val DOWNLOAD_CONCURRENCY = 4

        /**
         * The Sefaria index nodes serving each tefilla per nusach, or null when that
         * siddur does not carry it (those tefillot always use the built-in text).
         * Each siddur has its own tree, so the tables are not parallel.
         */
        fun sefariaRefs(type: TefillaType, nusach: Nusach): List<String>? = when (nusach) {
            Nusach.ASHKENAZ -> when (type) {
                TefillaType.SHACHARIT -> listOf("Siddur Ashkenaz, Weekday, Shacharit")
                TefillaType.MINCHA -> listOf("Siddur Ashkenaz, Weekday, Minchah")
                TefillaType.MAARIV -> listOf("Siddur Ashkenaz, Weekday, Maariv")
                TefillaType.BERACHOT -> listOf("Siddur Ashkenaz, Berachot")
                TefillaType.CHANUKKA -> listOf("Siddur Ashkenaz, Festivals, Chanukah")
                else -> null
            }
            Nusach.SEFARD -> when (type) {
                TefillaType.SHACHARIT ->
                    listOf("Siddur Sefard, Upon Arising", "Siddur Sefard, Weekday Shacharit")
                TefillaType.MINCHA -> listOf("Siddur Sefard, Weekday Mincha")
                TefillaType.MAARIV -> listOf("Siddur Sefard, Weekday Maariv")
                TefillaType.BERACHOT ->
                    listOf("Siddur Sefard, Blessings", "Siddur Sefard, Birchat HaMazon")
                TefillaType.CHANUKKA -> listOf("Siddur Sefard, Chanukah")
                else -> null
            }
            Nusach.EDOT_HAMIZRACH -> when (type) {
                TefillaType.SHACHARIT -> listOf(
                    "Siddur Edot HaMizrach, Preparatory Prayers",
                    "Siddur Edot HaMizrach, Weekday Shacharit"
                )
                TefillaType.MINCHA -> listOf("Siddur Edot HaMizrach, Weekday Mincha")
                TefillaType.MAARIV -> listOf("Siddur Edot HaMizrach, Weekday Arvit")
                TefillaType.BERACHOT -> listOf("Siddur Edot HaMizrach, Assorted Blessings and Prayers")
                TefillaType.CHANUKKA -> listOf("Siddur Edot HaMizrach, Hanukkah")
                else -> null
            }
        }

        private fun displayName(type: TefillaType): String = when (type) {
            TefillaType.SHACHARIT -> "Shacharit"
            TefillaType.MINCHA -> "Mincha"
            TefillaType.MINCHA_FAST -> "Mincha - Fast Day"
            TefillaType.MAARIV -> "Ma'ariv"
            TefillaType.BERACHOT -> "B'rachot"
            TefillaType.KIDDUSH_LEVANA -> "Kiddush Levana"
            TefillaType.ESTHER -> "Megillat Esther"
            TefillaType.CHANUKKA -> "Chanuka"
        }
    }
}

private fun CachedTefilla.toTefilla(nusach: Nusach) = Tefilla(
    tefillaName = tefillaName,
    // Conditions are tagged at load time (not cached), so heuristic improvements
    // apply without re-downloading.
    sections = SefariaConditionTagger.tag(
        sections.map { section ->
            TefillaSection(
                sectionName = section.name,
                paragraphs = section.paragraphs.map {
                    TefillaSectionParagraph(text = it.text, translation = it.translation, isHtml = true)
                }
            )
        }
    ),
    sourceDescription = buildString {
        append("Sefaria · Nusach ${nusach.displayName}")
        if (hebrewVersionTitle.isNotEmpty()) append(" · ").append(hebrewVersionTitle)
        translationVersionTitle?.let { append(" · ").append(it) }
    }
)
