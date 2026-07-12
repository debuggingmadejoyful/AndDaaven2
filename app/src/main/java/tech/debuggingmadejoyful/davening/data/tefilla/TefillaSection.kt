package tech.debuggingmadejoyful.davening.data.tefilla

data class TefillaSection (
    val sectionName: String,
    val paragraphs: List<TefillaSectionParagraph> = emptyList()
)