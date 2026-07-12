package tech.debuggingmadejoyful.davening.data.sefaria

import kotlinx.serialization.Serializable

/**
 * A node in a Sefaria complex-text index tree (v2 index API). Leaf nodes (no children)
 * are the readable refs; their full ref is the comma-joined titles from the root.
 */
@Serializable
data class SefariaIndexNode(
    val title: String = "",
    val heTitle: String = "",
    val nodes: List<SefariaIndexNode> = emptyList()
)

/** A leaf ref plus its display titles, produced by walking the index tree. */
data class SefariaLeafRef(
    val ref: String,
    val title: String,
    val heTitle: String
)

/** One edition/translation entry from the versions API. */
@Serializable
data class SefariaVersionInfo(
    val versionTitle: String = "",
    val shortVersionTitle: String = "",
    val language: String = "",
    val languageFamilyName: String = "",
    val license: String = "",
    val isSource: Boolean = false
)

/** The text of one leaf ref: Hebrew paragraphs index-aligned with an optional translation. */
data class SefariaLeafText(
    val hebrew: List<String>,
    val translation: List<String?>,
    val hebrewVersionTitle: String = "",
    val translationVersionTitle: String? = null
)

/** Live progress of an ongoing Sefaria download, for the blocking progress dialog. */
data class SefariaDownloadProgress(
    val tefillaName: String,
    val sectionsDone: Int,
    val sectionsTotal: Int,
    val tefillaIndex: Int = 1,
    val tefillaCount: Int = 1
)

/** A translation choice offered to the user; [selector] is the v3 texts `version=` value. */
data class TranslationOption(
    val selector: String,
    val label: String
) {
    companion object {
        val NONE = TranslationOption(selector = "", label = "None (Hebrew only)")
        val DEFAULT_ENGLISH = TranslationOption(selector = "translation", label = "English (default)")
    }
}

/** The on-disk cache format for a downloaded tefilla. */
@Serializable
data class CachedTefilla(
    val tefillaName: String,
    val translationSelector: String = "",
    val nusach: String = Nusach.ASHKENAZ.name,
    val hebrewVersionTitle: String = "",
    val translationVersionTitle: String? = null,
    val sections: List<CachedSection> = emptyList()
)

@Serializable
data class CachedSection(
    val name: String,
    val paragraphs: List<CachedParagraph> = emptyList()
)

@Serializable
data class CachedParagraph(
    val text: String,
    val translation: String? = null
)
