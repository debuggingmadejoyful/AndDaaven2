package tech.debuggingmadejoyful.davening.data.sefaria

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SefariaApiParsingTest {

    @Test
    fun `parseLeafText aligns translation with hebrew and keeps html`() {
        val body = """
            {
              "ref": "Siddur Ashkenaz, Weekday, Shacharit, Preparatory Prayers, Modeh Ani",
              "versions": [
                {
                  "versionTitle": "The Metsudah siddur, 1981",
                  "actualLanguage": "he",
                  "isSource": true,
                  "text": ["<b>מודה אני</b> לפניך", "ראשית חכמה", ""]
                },
                {
                  "versionTitle": "Metsudah translation",
                  "actualLanguage": "en",
                  "isSource": false,
                  "text": ["I give thanks", "The beginning of wisdom"]
                }
              ]
            }
        """.trimIndent()
        val text = SefariaApi.parseLeafText(body)
        assertEquals(3, text.hebrew.size)
        assertEquals("<b>מודה אני</b> לפניך", text.hebrew[0])
        assertEquals("I give thanks", text.translation[0])
        // Translation shorter than the source: missing entries align as null.
        assertNull(text.translation[2])
        assertEquals("The Metsudah siddur, 1981", text.hebrewVersionTitle)
        assertEquals("Metsudah translation", text.translationVersionTitle)
    }

    @Test
    fun `parseLeafText without translation gives null translations`() {
        val body = """
            {"versions": [{"versionTitle": "x", "isSource": true, "text": ["א", "ב"]}]}
        """.trimIndent()
        val text = SefariaApi.parseLeafText(body)
        assertEquals(listOf("א", "ב"), text.hebrew)
        assertEquals(listOf(null, null), text.translation)
    }

    @Test
    fun `parseIndex and collectLeafRefs build comma joined refs for nested nodes`() {
        val body = """
            {
              "title": "Siddur Ashkenaz",
              "schema": {
                "title": "Siddur Ashkenaz",
                "heTitle": "סידור אשכנז",
                "nodes": [
                  {
                    "title": "Weekday",
                    "heTitle": "ימי חול",
                    "nodes": [
                      {
                        "title": "Shacharit",
                        "heTitle": "שחרית",
                        "nodes": [
                          {"title": "Modeh Ani", "heTitle": "מודה אני", "depth": 1},
                          {
                            "title": "Korbanot",
                            "heTitle": "קרבנות",
                            "nodes": [{"title": "Kiyor", "heTitle": "כיור", "depth": 1}]
                          }
                        ]
                      }
                    ]
                  }
                ]
              }
            }
        """.trimIndent()
        val root = SefariaApi.parseIndex(body)
        val node = SefariaApi.findNode(root, "Siddur Ashkenaz, Weekday, Shacharit")!!
        assertEquals("Shacharit", node.title)
        val leaves = SefariaApi.collectLeafRefs(node, "Siddur Ashkenaz, Weekday, Shacharit")
        assertEquals(
            listOf(
                "Siddur Ashkenaz, Weekday, Shacharit, Modeh Ani",
                "Siddur Ashkenaz, Weekday, Shacharit, Korbanot, Kiyor"
            ),
            leaves.map { it.ref }
        )
        assertEquals("מודה אני", leaves[0].heTitle)
        assertNull(SefariaApi.findNode(root, "Siddur Ashkenaz, Weekday, Nonexistent"))
    }

    @Test
    fun `parseVersions reads version metadata`() {
        val body = """
            [
              {"versionTitle": "Metsudah", "language": "en", "languageFamilyName": "english",
               "license": "CC-BY", "isSource": false},
              {"versionTitle": "Torat Emet", "language": "he", "languageFamilyName": "hebrew",
               "license": "unknown", "isSource": true}
            ]
        """.trimIndent()
        val versions = SefariaApi.parseVersions(body)
        assertEquals(2, versions.size)
        assertEquals("english", versions[0].languageFamilyName)
        assertTrue(versions[1].isSource)
    }

    @Test
    fun `permissive license filter accepts redistribution and rejects NC and unknown`() {
        assertTrue(SefariaApi.isPermissiveLicense("Public Domain"))
        assertTrue(SefariaApi.isPermissiveLicense("CC0"))
        assertTrue(SefariaApi.isPermissiveLicense("CC-BY"))
        assertTrue(SefariaApi.isPermissiveLicense("CC-BY-SA"))
        assertFalse(SefariaApi.isPermissiveLicense("CC-BY-NC"))
        assertFalse(SefariaApi.isPermissiveLicense("unknown"))
        assertFalse(SefariaApi.isPermissiveLicense(""))
    }
}
