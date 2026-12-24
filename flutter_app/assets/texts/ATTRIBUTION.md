# Text attribution

The bundled texts were generated from the Sefaria library (https://www.sefaria.org, "Powered by Sefaria"). Licenses below were read from the `license` field Sefaria returns for each text version in the v3 texts API, cross-checked against `/api/texts/versions/<siddur>` and `/api/v3/texts`. Bundled texts were normalized (HTML and entity cleanup, paragraph splitting, and liturgical condition tagging) for offline display.

## Hebrew source versions

| Nusach | Version title | License | Source | Used for |
|---|---|---|---|---|
| Ashkenaz | The Metsudah siddur, 1981 | CC-BY | https://www.nli.org.il/he/books/NNL_ALEPH002211687 | Shacharit, Mincha (including Vidui and 13 Middot), Maariv, Birkat HaMazon, Kiddush Levana (`ashkenaz/kiddush_levana.json`, shared with Sefard) |
| Ashkenaz | The Metsudah siddur: a new linear siddur with English translation by Avrohom Davis, 1981 | CC-BY | https://www.nli.org.il/he/books/NNL_ALEPH002211687 | Rosh Chodesh Hallel (Psalms 113–118, closing blessing) |
| Ashkenaz | Daat Siddur Ashkenaz | Public Domain | http://www.daat.ac.il/daat/sidurim/tohen3.htm | Berachot, Chanukah, blessing before Hallel, Musaf for Rosh Chodesh |
| Ashkenaz | Tanach with Nikkud | Public Domain | http://www.tanach.us/Tanach.xml | Shacharit, Ten Commandments (Exodus 20:2–14) |
| Sefard | The Metsudah siddur, 1981 | CC-BY | https://www.nli.org.il/he/books/NNL_ALEPH002211687 | Shacharit, Mincha, Maariv, Birkat HaMazon |
| Sefard | Torat Emet 357 | Public Domain | http://www.toratemetfreeware.com/index.html?downloads | Introductory Prayers, Mincha fast-day reading, Blessings, Birkat HaMazon additions, Chanukah, Rosh Chodesh Hallel and Musaf |
| Edot HaMizrach | Shaliehsaboo Edition | CC0 | https://www.sefaria.org | Shacharit, Mincha, Maariv (including Sefirat HaOmer), Berachot, Chanukah, Kiddush Levana |
| Common | Tanach with Ta'amei Hamikra | Public Domain | http://www.tanach.us/Tanach.xml | Megillat Esther (Chapters 1–10) |

## English translations

| Nusach | Version title | License | Source | Used for |
|---|---|---|---|---|
| Ashkenaz | Translation based on the Metsudah linear siddur, by Avrohom Davis, 1981 | CC-BY | https://www.nli.org.il/he/books/NNL_ALEPH002211687 | Shacharit, Mincha, Maariv, Birkat HaMazon, Kiddush Levana |
| Ashkenaz | Sefaria Community Translation | CC0 | https://www.sefaria.org | Berachot, Maoz Tzur |
| Ashkenaz | The Standard Prayer Book, tr. by Simeon Singer, [1915] | Public Domain | http://sacred-texts.com/jud/spb/spb41.htm | Hanerot Hallalu |
| Ashkenaz | The Holy Scriptures: A New Translation (JPS 1917) | Public Domain | http://opensiddur.org/2010/08/%D7%AA%D7%A0%D7%B4%D7%9A-the-holy-scriptures-a-new-translation-jps-1917/ | Shacharit, Ten Commandments (Exodus 20:2–14) |
| Sefard | Translation based on the Metsudah linear siddur, by Avrohom Davis, 1981 | CC-BY | https://www.nli.org.il/he/books/NNL_ALEPH002211687 | Shacharit, Mincha, Maariv, Birkat HaMazon |
| Sefard | Sefaria Community Translation | CC0 | https://www.sefaria.org | Berachot excerpts |
| Common | The Holy Scriptures: A New Translation (JPS 1917) | Public Domain | http://opensiddur.org/2010/08/%D7%AA%D7%A0%D7%B4%D7%9A-the-holy-scriptures-a-new-translation-jps-1917/ | Megillat Esther (Chapters 1–10) |

Edot HaMizrach files carry no English translation at present.

CC-BY attribution: Hebrew text and English translation from The Metsudah Siddur by Rabbi Avrohom Davis (1981), as published on Sefaria, under Creative Commons Attribution (CC-BY; https://creativecommons.org/licenses/by/4.0/ and https://creativecommons.org/licenses/by/3.0/).

## Fonts

The Hebrew prayer text can be shown in one of four bundled fonts (Preferences, Hebrew font) or in the system font. Licences and copyright notices below were read from the `LICENSE` file in each upstream archive and from the embedded copyright tables inside each font file. The font files are unmodified.

| Font | Copyright holders and notices | Version | Licence | Source |
|---|---|---|---|---|
| Shofar (Regular, Demi-Bold) | Copyright 2010–2012 Yoram Gnat (Culmus project); Hebrew cantillation GSUB/GPOS OpenType positioning rules Copyright (c) 2010 Yoram Gnat (inspired by Hebrew OpenType Layout logic Copyright (c) 2003 & 2007 Ralph Hancock & John Hudson, MIT); Latin glyphs and punctuation Copyright (c) 1999 (URW)++ Design & Development | 1.6 / 0.150yg | GPL v2 with font exception | https://culmus.sourceforge.io/taamim/Shofar.zip |
| Keter YG (Medium, Bold) | Copyright (c) 2009–2010 Yoram Gnat (Culmus project), Reserved Font Name `Keter YG`; Hebrew OpenType Layout logic Copyright (c) 2003 & 2007 Ralph Hancock & John Hudson (MIT License) | 0.103yg | GPL v2 with font exception | https://culmus.sourceforge.io/taamim/KeterYG.zip |
| Taamey D (Medium) | Copyright (c) 2021 Ben Denckla, Reserved Font Name `Taamey D`; derived from Taamey Frank CLM Medium (Hebrew glyphs Copyright (c) 2009–2010 Yoram Gnat; Latin glyphs from Century Schoolbook L Copyright (c) 1999 (URW)++ Design & Development) | 0.921 | GPL v2 with font exception | https://github.com/bdenckla/Taamey_D/releases/tag/v0.921-2 |
| Taamey David CLM (Medium, Bold) | Copyright (c) 2009–2010 Yoram Gnat (Culmus project), Reserved Font Name `Taamey David CLM`; Hebrew glyphs Copyright 2002–2008 Maxim Iorsh; Hebrew OpenType Layout logic Copyright (c) 2003 & 2007 Ralph Hancock & John Hudson (MIT License), implemented by Yoram Gnat; Latin glyphs and part of punctuation Copyright 1990 Bitstream Inc. | 0.110 | GPL v2 with font exception | https://culmus.sourceforge.io/taamim/TaameyDavidCLM.zip |

The GPL v2 font exception reads: "As a special exception, if you create a document which uses this font, and embed this font or unaltered portions of this font into the document, this font does not by itself cause the resulting document to be covered by the GNU General Public License. This exception does not however invalidate any other reasons why the document might be covered by the GNU General Public License. If you modify this font, you may extend this exception to your version of the font, but you are not obligated to do so. If you do not wish to do so, delete this exception statement from your version."

Complete corresponding source code (including editable FontForge `.sfd` font sources) and licence files are available at https://davening.debuggingmadejoyful.tech/licenses/ as well as from the upstream archives listed above, under the GNU General Public License Version 2 written-source offer. The full text of each font `LICENSE`, the MIT Licence for Ralph Hancock and John Hudson's OpenType layout logic, and `GNU-GPL` Version 2 are bundled in the app and viewable below.
