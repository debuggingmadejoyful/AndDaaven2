package tech.debuggingmadejoyful.davening.data.liturgy

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaCondition
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSection
import tech.debuggingmadejoyful.davening.data.tefilla.TefillaSectionParagraph

class SefariaConditionTaggerTest {

    private fun section(name: String, vararg paragraphs: String) = TefillaSection(
        sectionName = name,
        paragraphs = paragraphs.map { TefillaSectionParagraph(text = it, isHtml = true) }
    )

    @Test
    fun `tachanun and hallel section titles are tagged`() {
        val tagged = SefariaConditionTagger.tag(
            listOf(section("תחנון", "טקסט"), section("הלל", "טקסט"), section("קריאת שמע", "טקסט"))
        )
        assertEquals(TefillaCondition.TACHANUN, tagged[0].condition)
        assertEquals(TefillaCondition.HALLEL, tagged[1].condition)
        assertNull(tagged[2].condition)
    }

    @Test
    fun `nefilat apayim is tagged in both chaser and malei spellings`() {
        // Sefaria's Ashkenaz siddur spells it with a double yud (נפילת אפיים).
        val tagged = SefariaConditionTagger.tag(
            listOf(section("נפילת אפיים", "טקסט"), section("נפילת אפים", "טקסט"))
        )
        assertEquals(TefillaCondition.TACHANUN, tagged[0].condition)
        assertEquals(TefillaCondition.TACHANUN, tagged[1].condition)
    }

    @Test
    fun `omer section title is tagged`() {
        val tagged = SefariaConditionTagger.tag(listOf(section("ספירת העומר", "טקסט")))
        assertEquals(TefillaCondition.OMER, tagged[0].condition)
    }

    @Test
    fun `yaaleh veyavo paragraph is recognised through html and nikud`() {
        val tagged = SefariaConditionTagger.tag(
            listOf(
                section(
                    "עמידה",
                    "<small>בראש חודש:</small> אֱלֹהֵינוּ וֵאלֹהֵי אֲבוֹתֵינוּ, יַעֲלֶה וְיָבֹא וְיַגִּיעַ וְיֵרָאֶה"
                )
            )
        )
        assertEquals(TefillaCondition.YAALEH_VEYAVO, tagged[0].paragraphs[0].condition)
    }

    @Test
    fun `al hanissim paragraphs are recognised`() {
        val tagged = SefariaConditionTagger.tag(
            listOf(
                section(
                    "מודים",
                    "עַל הַנִּסִּים וְעַל הַפֻּרְקָן וְעַל הַגְּבוּרוֹת",
                    "בִּימֵי מַתִּתְיָהוּ בֶּן יוֹחָנָן כֹּהֵן גָּדוֹל",
                    "בִּימֵי מָרְדְּכַי וְאֶסְתֵּר בְּשׁוּשַׁן הַבִּירָה"
                )
            )
        )
        assertEquals(TefillaCondition.AL_HANISSIM, tagged[0].paragraphs[0].condition)
        assertEquals(TefillaCondition.AL_HANISSIM_CHANUKA, tagged[0].paragraphs[1].condition)
        assertEquals(TefillaCondition.AL_HANISSIM_PURIM, tagged[0].paragraphs[2].condition)
    }

    @Test
    fun `short seasonal rain lines are tagged`() {
        val tagged = SefariaConditionTagger.tag(
            listOf(
                section(
                    "עמידה",
                    "מַשִּׁיב הָרוּחַ וּמוֹרִיד הַגֶּשֶׁם",
                    "מוֹרִיד הַטָּל",
                    "וְתֵן טַל וּמָטָר לִבְרָכָה",
                    "וְתֵן בְּרָכָה"
                )
            )
        )
        assertEquals(TefillaCondition.MASHIV_HARUACH, tagged[0].paragraphs[0].condition)
        assertEquals(TefillaCondition.MORID_HATAL, tagged[0].paragraphs[1].condition)
        assertEquals(TefillaCondition.VTEN_TAL_UMATAR, tagged[0].paragraphs[2].condition)
        assertEquals(TefillaCondition.VTEN_BRACHA, tagged[0].paragraphs[3].condition)
    }

    @Test
    fun `a full blessing mentioning the rain phrase inline is not tagged`() {
        val fullBlessing = "בָּרֵךְ עָלֵינוּ יְיָ אֱלֹהֵינוּ אֶת הַשָּׁנָה הַזֹּאת וְאֶת כָּל מִינֵי " +
            "תְבוּאָתָהּ לְטוֹבָה וְתֵן טַל וּמָטָר לִבְרָכָה עַל פְּנֵי הָאֲדָמָה וְשַׂבְּעֵנוּ מִטּוּבָהּ " +
            "וּבָרֵךְ שְׁנָתֵנוּ כַּשָּׁנִים הַטּוֹבוֹת בָּרוּךְ אַתָּה יְיָ מְבָרֵךְ הַשָּׁנִים"
        val tagged = SefariaConditionTagger.tag(listOf(section("עמידה", fullBlessing)))
        assertNull(tagged[0].paragraphs[0].condition)
    }
}
