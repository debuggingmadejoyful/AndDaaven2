package tech.debuggingmadejoyful.davening.data.tefilla

data class TefillaSectionParagraph(
    val text: String,
    /** Optional translation rendered below the Hebrew text (Sefaria source only). */
    val translation: String? = null,
    /** Sefaria texts carry inline HTML (<b>, <small> instructions); built-in assets are plain. */
    val isHtml: Boolean = false,
    /** Day-dependent insertion this paragraph is; null for unconditional text. */
    val condition: TefillaCondition? = null
)
