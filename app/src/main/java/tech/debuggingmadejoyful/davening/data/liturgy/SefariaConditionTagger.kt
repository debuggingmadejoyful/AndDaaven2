package tech.debuggingmadejoyful.davening.data.liturgy

import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSection

/**
 * Heuristically tags Sefaria-sourced sections/paragraphs with liturgy conditions.
 * Built-in assets carry explicit {{MARKER}} tags; Sefaria texts are recognised by
 * normalised (HTML- and nikud-stripped) section titles and paragraph openings.
 * Deliberately conservative: a paragraph is tagged only when it *is* the insertion
 * (the phrase appears at/near its start, or the paragraph is short), not when a full
 * blessing merely mentions the phrase inline — a false "not said today" dim over a
 * whole blessing is worse than no tag.
 */
object SefariaConditionTagger {

    fun tag(sections: List<TefillaSection>): List<TefillaSection> = sections.map { section ->
        val sectionCondition = sectionCondition(section.sectionName)
        section.copy(
            condition = sectionCondition,
            paragraphs = section.paragraphs.map { paragraph ->
                val condition = paragraphCondition(normalize(paragraph.text))
                if (condition != null) paragraph.copy(condition = condition) else paragraph
            }
        )
    }

    private fun sectionCondition(rawName: String): TefillaCondition? {
        val name = normalize(rawName).lowercase()
        return when {
            // "נפילת אפ" catches both spellings — אפים (chaser) and Sefaria's אפיים (malei).
            name.contains("תחנון") || name.contains("נפילת אפ") ||
                name.contains("tachanun") -> TefillaCondition.TACHANUN
            name.contains("אבינו מלכנו") || name.contains("avinu malkenu") ->
                TefillaCondition.AVINU_MALKENU
            name.contains("והוא רחום") -> TefillaCondition.VEHU_RACHUM
            name.contains("עומר") || name.contains("omer") -> TefillaCondition.OMER
            name == "הלל" || name.contains("hallel") -> TefillaCondition.HALLEL
            name == "לדוד" -> TefillaCondition.LEDAVID
            else -> null
        }
    }

    private fun paragraphCondition(n: String): TefillaCondition? {
        fun nearStart(phrase: String, window: Int = 40): Boolean {
            val index = n.indexOf(phrase)
            return index in 0 until window
        }
        return when {
            nearStart("יעלה ויבא") || nearStart("יעלה ויבוא") -> TefillaCondition.YAALEH_VEYAVO
            nearStart("בימי מתתיהו", 80) -> TefillaCondition.AL_HANISSIM_CHANUKA
            nearStart("בימי מרדכי", 80) -> TefillaCondition.AL_HANISSIM_PURIM
            nearStart("על הנסים") || nearStart("על הניסים") -> TefillaCondition.AL_HANISSIM
            n.length < 60 && n.contains("משיב הרוח") -> TefillaCondition.MASHIV_HARUACH
            n.length < 40 && n.contains("מוריד הטל") -> TefillaCondition.MORID_HATAL
            n.length < 80 && n.contains("ותן טל ומטר") -> TefillaCondition.VTEN_TAL_UMATAR
            n.length < 60 && n.contains("ותן ברכה") -> TefillaCondition.VTEN_BRACHA
            nearStart("זכרנו לחיים", 20) || nearStart("מי כמוך אב הרחמים", 20) ||
                nearStart("וכתוב לחיים", 20) || nearStart("בספר חיים", 20) ->
                TefillaCondition.ASERET_YEMEI_TESHUVA
            nearStart("עננו", 10) -> TefillaCondition.FAST_DAY
            else -> null
        }
    }

    /**
     * Strips HTML tags, nikud/teamim and Hebrew punctuation so phrase matching works
     * across Sefaria's differently-pointed versions. Maqaf becomes a space.
     */
    fun normalize(text: String): String = text
        .replace(HTML_TAG, "")
        .replace('־', ' ') // maqaf
        .replace(HEBREW_MARKS, "")
        .replace(WHITESPACE, " ")
        .trim()

    private val HTML_TAG = Regex("<[^>]*>")

    // Cantillation + points (0591–05C7) and geresh/gershayim (05F3/05F4) + ASCII quotes.
    private val HEBREW_MARKS = Regex("[\\u0591-\\u05C7\\u05F3\\u05F4'\"″׳]")

    private val WHITESPACE = Regex("\\s+")
}
