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
