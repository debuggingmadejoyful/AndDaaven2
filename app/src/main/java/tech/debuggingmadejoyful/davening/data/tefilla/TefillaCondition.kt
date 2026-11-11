package tech.debuggingmadejoyful.davening.data.tefilla

/**
 * Calendar-dependent insertions/omissions a section or paragraph can be tagged with.
 * Built-in assets carry an explicit `{{NAME}}` marker at the start of a section-name or
 * paragraph line (stripped by [TefillaRepositoryImpl.parseSections]); Sefaria texts are
 * tagged heuristically by SefariaConditionTagger. LiturgyEngine decides, per liturgical
 * day, whether each condition is said today.
 */
enum class TefillaCondition(val displayName: String) {
    YAALEH_VEYAVO("Ya'aleh V'Yavo"),
    AL_HANISSIM("Al HaNissim"),
    AL_HANISSIM_CHANUKA("Al HaNissim — Chanuka"),
    AL_HANISSIM_PURIM("Al HaNissim — Purim"),
    MASHIV_HARUACH("Mashiv HaRuach (winter)"),
    MORID_HATAL("Morid HaTal (summer)"),
    VTEN_TAL_UMATAR("V'Ten Tal U'Matar (winter)"),
    VTEN_BRACHA("V'Ten Bracha (summer)"),
    TACHANUN("Tachanun"),
    VEHU_RACHUM("V'Hu Rachum (Mon/Thu Tachanun)"),
    AVINU_MALKENU("Avinu Malkenu"),
    ASERET_YEMEI_TESHUVA("Aseret Yemei Teshuva additions"),
    FAST_DAY("Fast-day additions (Aneinu)"),
    HALLEL("Hallel"),
    ROSH_CHODESH("Rosh Chodesh additions"),
    CHOL_HAMOED("Chol HaMoed additions"),
    SUKKOT("Sukkot additions"),
    OMER("Sefirat HaOmer"),
    LEDAVID("L'David (Elul–Sukkot)")
}
