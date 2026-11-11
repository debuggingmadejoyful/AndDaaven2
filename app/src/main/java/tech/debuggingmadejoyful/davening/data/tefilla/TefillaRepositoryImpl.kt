package tech.debuggingmadejoyful.davening.data.tefilla

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.IOException

class TefillaRepositoryImpl(private val applicationContext: Context) : TefillaRepository {
    fun getTefillaPath(type: TefillaType): String {
        when (type) {
            TefillaType.SHACHARIT -> return "shacharit-ashkenaz.utf8"
            TefillaType.MINCHA -> return "mincha-ashkenaz.utf8"
            TefillaType.MINCHA_FAST -> return "minchafast-ashkenaz.utf8"
            TefillaType.MAARIV -> return "maariv-ashkenaz.utf8"
            TefillaType.BERACHOT -> return "other-ashkenaz.utf8"
            TefillaType.KIDDUSH_LEVANA -> return "kiddush-levana-ashkenaz.utf8"
            TefillaType.ESTHER -> return "ester.utf8"
            TefillaType.CHANUKKA -> return "chanukka.utf8"
        }
    }

    fun getTefillaName(type: TefillaType): String {
        when (type) {
            TefillaType.SHACHARIT -> return "Shacharit"
            TefillaType.MINCHA -> return "Mincha"
            TefillaType.MINCHA_FAST -> return "Mincha - Fast Day"
            TefillaType.MAARIV -> return "Ma'ariv"
            TefillaType.BERACHOT -> return "B'rachot"
            TefillaType.KIDDUSH_LEVANA -> return "Kiddush Levana"
            TefillaType.ESTHER -> return "Megillat Esther"
            TefillaType.CHANUKKA -> return "Chanuka"
        }
    }

    override suspend fun getTefilla(type: TefillaType): Result<Tefilla> =
        withContext(Dispatchers.IO) {
            try {
                val rawText =
                    applicationContext.assets.open(getTefillaPath(type)).bufferedReader().readText()
                Result.Success(
                    Tefilla(
                        tefillaName = getTefillaName(type),
                        sections = parseSections(rawText),
                        sourceDescription = "Built-in text · Nusach Ashkenaz"
                    )
                )
            } catch (e: IOException) {
                Result.Error(e)
            }
        }

    companion object {
        // A leading {{CONDITION_NAME}} marker on a section-name or paragraph line.
        // Android's ICU regex (unlike the JVM's) rejects unescaped closing braces.
        private val CONDITION_MARKER = Regex("""^\{\{([A-Z_]+)\}\}""")

        /**
         * Sections are separated by a vertical tab; the first line of a section is its name.
         * A separator followed by a blank line continues the previous section. Assets use
         * CRLF line endings, so every line must be trimmed before it is inspected.
         * A line may start with a `{{CONDITION}}` marker (see [TefillaCondition]) tagging
         * that paragraph — or, on the name line, the whole section — as day-dependent.
         */
        fun parseSections(rawText: String): List<TefillaSection> {
            val sections: MutableList<TefillaSection> = mutableListOf()
            for (rawSection in rawText.split('\u000b')) {
                val lines = rawSection.split("\n").map { it.trim() }
                val (sectionCondition, name) = extractCondition(lines.first())
                val paragraphs = lines.drop(1)
                    .filter { it.isNotEmpty() }
                    .map { line ->
                        val (condition, text) = extractCondition(line)
                        TefillaSectionParagraph(text = text, condition = condition)
                    }
                    .filter { it.text.isNotEmpty() }
                if (name.isNotEmpty()) {
                    sections.add(TefillaSection(name, paragraphs, condition = sectionCondition))
                } else if (sections.isNotEmpty()) {
                    val previous = sections.removeAt(sections.lastIndex)
                    sections.add(previous.copy(paragraphs = previous.paragraphs + paragraphs))
                }
            }
            return sections
        }

        /** Splits an optional leading {{CONDITION}} marker off a line. Unknown names are stripped. */
        fun extractCondition(line: String): Pair<TefillaCondition?, String> {
            val match = CONDITION_MARKER.find(line) ?: return null to line
            val condition = TefillaCondition.entries.firstOrNull { it.name == match.groupValues[1] }
            return condition to line.removePrefix(match.value).trim()
        }
    }
}
