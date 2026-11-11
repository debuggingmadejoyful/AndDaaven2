package tech.debuggingmadejoyful.davening.data.tefilla

data class TefillaSection (
    val sectionName: String,
    val paragraphs: List<TefillaSectionParagraph> = emptyList(),
    /** Day-dependent condition covering the whole section (e.g. Tachanun, Hallel). */
    val condition: TefillaCondition? = null
)
