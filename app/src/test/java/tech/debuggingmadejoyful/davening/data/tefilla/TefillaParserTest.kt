package tech.debuggingmadejoyful.davening.data.tefilla

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Tests for [TefillaRepositoryImpl.parseSections]. The bundled assets use CRLF line
 * endings, so the parser must tolerate a carriage return on every line.
 */
class TefillaParserTest {

    // The section separator; kept out of the source as a literal control character.
    private val sep = 11.toChar()

    @Test
    fun `section name and paragraphs are trimmed of carriage returns`() {
        val raw = "First Section\r\nParagraph one\r\nParagraph two\r\n"

        val sections = TefillaRepositoryImpl.parseSections(raw)

        assertEquals(1, sections.size)
        assertEquals("First Section", sections[0].sectionName)
        assertEquals(
            listOf("Paragraph one", "Paragraph two"),
            sections[0].paragraphs.map { it.text })
    }

    @Test
    fun `separator followed by blank CRLF line continues the previous section`() {
        val raw = "Section A\r\nPara 1\r\n" + sep + "\r\nPara 2\r\n" + sep + "Section B\r\nPara 3\r\n"

        val sections = TefillaRepositoryImpl.parseSections(raw)

        assertEquals(listOf("Section A", "Section B"), sections.map { it.sectionName })
        assertEquals(listOf("Para 1", "Para 2"), sections[0].paragraphs.map { it.text })
        assertEquals(listOf("Para 3"), sections[1].paragraphs.map { it.text })
    }

    @Test
    fun `leading blank chunk before the first section is ignored`() {
        val raw = "" + sep + "Section A\r\nPara 1\r\n"

        val sections = TefillaRepositoryImpl.parseSections(raw)

        assertEquals(listOf("Section A"), sections.map { it.sectionName })
    }

    @Test
    fun `paragraph condition marker is parsed and stripped`() {
        val raw = "Section\r\n{{YAALEH_VEYAVO}}Paragraph text\r\nPlain paragraph\r\n"

        val sections = TefillaRepositoryImpl.parseSections(raw)

        assertEquals(null, sections[0].condition)
        assertEquals(TefillaCondition.YAALEH_VEYAVO, sections[0].paragraphs[0].condition)
        assertEquals("Paragraph text", sections[0].paragraphs[0].text)
        assertEquals(null, sections[0].paragraphs[1].condition)
    }

    @Test
    fun `section condition marker on the name line tags the whole section`() {
        val raw = "{{TACHANUN}}Section Name\r\nParagraph\r\n"

        val sections = TefillaRepositoryImpl.parseSections(raw)

        assertEquals(TefillaCondition.TACHANUN, sections[0].condition)
        assertEquals("Section Name", sections[0].sectionName)
        assertEquals(null, sections[0].paragraphs[0].condition)
    }

    @Test
    fun `unknown condition marker is stripped without tagging`() {
        val raw = "Section\r\n{{NOT_A_CONDITION}}Paragraph text\r\n"

        val sections = TefillaRepositoryImpl.parseSections(raw)

        assertEquals(null, sections[0].paragraphs[0].condition)
        assertEquals("Paragraph text", sections[0].paragraphs[0].text)
    }

    @Test
    fun `bundled assets carry the expected condition tags`() {
        fun parse(name: String) =
            TefillaRepositoryImpl.parseSections(File(bundledAssetsDir(), name).readText())

        val shacharit = parse("shacharit-ashkenaz.utf8")
        val shacharitParagraphs = shacharit.flatMap { it.paragraphs }
        val shacharitParagraphConditions = shacharitParagraphs.mapNotNull { it.condition }.toSet()
        assertTrue(TefillaCondition.YAALEH_VEYAVO in shacharitParagraphConditions)
        assertTrue(TefillaCondition.AL_HANISSIM_CHANUKA in shacharitParagraphConditions)
        assertTrue(TefillaCondition.AL_HANISSIM_PURIM in shacharitParagraphConditions)
        assertTrue(TefillaCondition.MASHIV_HARUACH in shacharitParagraphConditions)
        assertTrue(TefillaCondition.VTEN_TAL_UMATAR in shacharitParagraphConditions)
        assertTrue(TefillaCondition.VTEN_BRACHA in shacharitParagraphConditions)
        assertTrue(TefillaCondition.FAST_DAY in shacharitParagraphConditions)
        val shacharitSectionConditions = shacharit.mapNotNull { it.condition }.toSet()
        assertTrue(TefillaCondition.TACHANUN in shacharitSectionConditions)
        assertTrue(TefillaCondition.VEHU_RACHUM in shacharitSectionConditions)
        assertTrue(TefillaCondition.AVINU_MALKENU in shacharitSectionConditions)
        assertTrue(TefillaCondition.HALLEL in shacharitSectionConditions)
        assertTrue(TefillaCondition.ROSH_CHODESH in shacharitSectionConditions)
        assertTrue(TefillaCondition.CHOL_HAMOED in shacharitSectionConditions)
        assertTrue(TefillaCondition.LEDAVID in shacharitSectionConditions)

        val maariv = parse("maariv-ashkenaz.utf8")
        assertTrue(maariv.any { it.condition == TefillaCondition.OMER })
        assertTrue(maariv.any { it.condition == TefillaCondition.LEDAVID })
        assertTrue(maariv.flatMap { it.paragraphs }.any { it.condition == TefillaCondition.YAALEH_VEYAVO })

        val other = parse("other-ashkenaz.utf8")
        val otherConditions = other.flatMap { it.paragraphs }.mapNotNull { it.condition }.toSet()
        assertTrue(TefillaCondition.YAALEH_VEYAVO in otherConditions)
        assertTrue(TefillaCondition.AL_HANISSIM_CHANUKA in otherConditions)
        assertTrue(TefillaCondition.ROSH_CHODESH in otherConditions)
        assertTrue(TefillaCondition.SUKKOT in otherConditions)
    }

    @Test
    fun `no residual marker syntax survives parsing of any bundled asset`() {
        val assetFiles = bundledAssetsDir().listFiles { file -> file.name.endsWith(".utf8") }
        for (file in assetFiles!!) {
            val sections = TefillaRepositoryImpl.parseSections(file.readText())
            for (section in sections) {
                assertTrue(
                    "${file.name} section name still contains a marker: ${section.sectionName}",
                    !section.sectionName.contains("{{")
                )
                section.paragraphs.forEach { paragraph ->
                    assertTrue(
                        "${file.name} paragraph still contains a marker: ${paragraph.text.take(40)}",
                        !paragraph.text.contains("{{")
                    )
                }
            }
        }
    }

    @Test
    fun `every bundled asset parses to non-blank section names and paragraphs`() {
        val assetFiles = bundledAssetsDir().listFiles { file -> file.name.endsWith(".utf8") }
        assertTrue("no .utf8 assets found", !assetFiles.isNullOrEmpty())

        for (file in assetFiles!!) {
            val sections = TefillaRepositoryImpl.parseSections(file.readText())
            assertTrue("${file.name} parsed to no sections", sections.isNotEmpty())
            sections.forEachIndexed { index, section ->
                assertTrue(
                    "${file.name} section $index has a blank name",
                    section.sectionName.isNotBlank()
                )
                section.paragraphs.forEach { paragraph ->
                    assertTrue(
                        "${file.name} section '${section.sectionName}' has a blank paragraph",
                        paragraph.text.isNotBlank()
                    )
                }
            }
        }
    }

    private fun bundledAssetsDir(): File =
        // Unit tests usually run with the module directory as the working directory,
        // but fall back to the repo root just in case.
        listOf("src/main/assets", "app/src/main/assets").map(::File).first { it.isDirectory }
}
