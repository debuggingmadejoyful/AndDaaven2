import re

import markup

CONDITIONS = (
    "YAALEH_VEYAVO",
    "AL_HANISSIM",
    "AL_HANISSIM_CHANUKA",
    "AL_HANISSIM_PURIM",
    "MASHIV_HARUACH",
    "MORID_HATAL",
    "VTEN_TAL_UMATAR",
    "VTEN_BRACHA",
    "TACHANUN",
    "VEHU_RACHUM",
    "AVINU_MALKENU",
    "ASERET_YEMEI_TESHUVA",
    "FAST_DAY",
    "HALLEL",
    "ROSH_CHODESH",
    "CHOL_HAMOED",
    "SUKKOT",
    "OMER",
    "LEDAVID",
    "TISHA_BEAV",
    "CHOL_HAMOED_PESACH",
    "FULL_HALLEL",
    "MOTZAEI_SHABBAT",
    "DIASPORA_ONLY",
    "SHABBAT",
    "YOM_TOV",
    "MIZMOR_LETODA",
    "LAMNATZEACH",
    "MAGDIL",
    "MIGDOL",
    "STATE_OF_ISRAEL",
    "TORAH_READING",
)

LABELS = (
    ("AYT", re.compile(r"^\(?ו?[בל]?עשי?ת\b|עשרת ימי (ה)?תשובה|^\(?בשבת שובה")),
    ("WINTER", re.compile(r"^\(?ו?[בל]?(חורף|חרף)\b|ימות הגשמים")),
    ("SUMMER", re.compile(r"^\(?ו?[בל]?קיץ\b|ימות החמה")),
    ("RC_CHM", re.compile(r"^\(?[בל]רח ו?ב?חוהמ|^\(?בראש חו?דש ובחול המועד")),
    ("RC", re.compile(r"^\(?ו?(ב|ל|בליל )(רח|ראש חו?דש)\b")),
    ("CHM", re.compile(r"^\(?ו?[בל](חוהמ|חול המועד)\b")),
    ("PESACH", re.compile(r"^\(?ו?[בל](פסח|חג המצות)\b")),
    ("SUKKOT", re.compile(r"^\(?ו?[בל](סכות|סוכות|חג הסכות|חג הסוכות)\b")),
    ("YOM_TOV", re.compile(r"^\(?ו?[בל](רה|רהש|ראש השנה|יוט|יום טוב|שבועות|שבעות|שע|שמיני עצרת|יוכ|יום הכפורים)\b|^\(?ילדים האוכלים|^\(?לשע ושת")),
    ("CHANUKA_PURIM", re.compile(r"^\(?ו?[בל]חנוכה ו?(ב|ל)?פורים")),
    ("CHANUKA", re.compile(r"^\(?ו?[בל]חנוכה\b")),
    ("PURIM", re.compile(r"^\(?ו?[בל]פורים\b")),
    ("FAST", re.compile(r"^\(?ו?(ב|ל|ביום )(תענית|תעניות|תצ|צום)\b|תשעה באב|^\(?נוסח עננו|^\(?בתענית ציבור")),
    ("MON_THU", re.compile(r"^\(?ו?(ב|ל)?(ימי |ימים )?שני וחמישי")),
)

DIVINE_NAME = r"(יהוה|ה|יי|יקוק|יהו?ה|אדני)"


SKIP_WORDS = re.compile(r"מדלגי[ןם]|מדלג |אין אומרים|אין אומר |אין גומרים")


def label_kind(label_text):
    if SKIP_WORDS.search(markup.normalize(label_text)):
        return None
    text = markup.normalize(label_text).lstrip("([ ").replace("[", "").replace("]", "")
    text = re.sub(r"[.,:;]", " ", text)
    text = re.sub(r"\s+", " ", text).strip()
    for kind, pattern in LABELS:
        if pattern.search(text):
            return kind
    return None


def label_condition(kind, body, tefilla):
    if kind is None:
        return None
    if kind == "AYT":
        return "ASERET_YEMEI_TESHUVA"
    if kind == "WINTER":
        if "משיב הרוח" in body:
            return "MASHIV_HARUACH"
        if "טל ומטר" in body or body.startswith("ברך עלינו"):
            return "VTEN_TAL_UMATAR"
        return None
    if kind == "SUMMER":
        if "מוריד הטל" in body:
            return "MORID_HATAL"
        if "ותן ברכה" in body or body.startswith("ברכנו") or body in ("ברכה", "ברכה לברכה"):
            return "VTEN_BRACHA"
        return None
    if kind == "RC_CHM":
        return "YAALEH_VEYAVO"
    if kind == "RC":
        return "YAALEH_VEYAVO" if has_yaaleh(body) else "ROSH_CHODESH"
    if kind == "CHM":
        return "SUKKOT" if ("סוכות" in body or "סכות" in body) else "CHOL_HAMOED"
    if kind == "YOM_TOV":
        return "YAALEH_VEYAVO" if tefilla == "BERACHOT" else None
    if tefilla == "BERACHOT" and kind in ("PESACH", "SUKKOT", "CHM"):
        return "YAALEH_VEYAVO"
    if kind == "PESACH":
        return "CHOL_HAMOED"
    if kind == "SUKKOT":
        return "SUKKOT"
    if kind == "CHANUKA_PURIM":
        return "AL_HANISSIM"
    if kind == "CHANUKA":
        return "AL_HANISSIM_CHANUKA"
    if kind == "PURIM":
        return "AL_HANISSIM_PURIM"
    if kind == "FAST":
        return "FAST_DAY"
    if kind == "MON_THU":
        return "VEHU_RACHUM" if tefilla == "SHACHARIT" else None
    return None


def announcer_conditions(kind):
    return {
        "AYT": {"ASERET_YEMEI_TESHUVA", "AVINU_MALKENU"},
        "WINTER": {"MASHIV_HARUACH", "VTEN_TAL_UMATAR"},
        "SUMMER": {"MORID_HATAL", "VTEN_BRACHA"},
        "RC_CHM": {"YAALEH_VEYAVO"},
        "RC": {"YAALEH_VEYAVO", "ROSH_CHODESH", "HALLEL"},
        "CHM": {"YAALEH_VEYAVO", "CHOL_HAMOED", "SUKKOT"},
        "PESACH": {"CHOL_HAMOED", "YAALEH_VEYAVO"},
        "SUKKOT": {"SUKKOT", "YAALEH_VEYAVO"},
        "YOM_TOV": {"YAALEH_VEYAVO"},
        "CHANUKA_PURIM": {"AL_HANISSIM"},
        "CHANUKA": {"AL_HANISSIM_CHANUKA", "AL_HANISSIM"},
        "PURIM": {"AL_HANISSIM_PURIM", "AL_HANISSIM"},
        "FAST": {"FAST_DAY", "AVINU_MALKENU"},
        "MON_THU": {"VEHU_RACHUM"},
    }.get(kind, set())


def is_negative_announcer(text):
    return bool(re.search(r"(^| )(אין|לא|ואין|ולא) (אומרים|אומר|יאמר|נוהגים|מוסיפים)", text))


def may_announce_forward(kind, text):
    if kind in ("WINTER", "SUMMER"):
        return True
    stripped = text.strip(" :")
    if text.rstrip().endswith(":") and len(stripped.split()) <= 3 and not re.search(r"אומרים|אומר", stripped):
        return True
    if len(stripped.split()) <= 2 and not re.search(r"אומרים|אומר", stripped):
        return True
    return bool(re.search(r"(מוסיפים|מוסיפין|מוסיף|יוסיף)$", text.strip(" :")))


def standalone_announcer_condition(kind, tefilla):
    return {
        "AYT": "ASERET_YEMEI_TESHUVA",
        "RC": "ROSH_CHODESH",
        "RC_CHM": "YAALEH_VEYAVO",
        "CHANUKA_PURIM": "AL_HANISSIM",
        "CHANUKA": "AL_HANISSIM_CHANUKA",
        "PURIM": "AL_HANISSIM_PURIM",
        "FAST": "FAST_DAY",
        "MON_THU": "VEHU_RACHUM" if tefilla == "SHACHARIT" else None,
    }.get(kind)


def has_yaaleh(body):
    return near_start(body, "יעלה ויבא", 60) or near_start(body, "יעלה ויבוא", 60)


def near_start(text, phrase, window=40):
    index = text.find(phrase)
    return 0 <= index < window


def content_condition(body):
    if has_yaaleh(body):
        return "YAALEH_VEYAVO"
    if re.match(r"^וזכרנו |^זכרנו ", body) and "בו לטובה" in body[:40]:
        return "YAALEH_VEYAVO"
    if near_start(body, "בימי מתתיהו", 80) or near_start(body, "בימי מתתיה ", 80):
        return "AL_HANISSIM_CHANUKA"
    if near_start(body, "בימי מרדכי", 80):
        return "AL_HANISSIM_PURIM"
    if near_start(body, "על הנסים", 12) or near_start(body, "על הניסים", 12) or near_start(body, "ועל הנסים", 12):
        return "AL_HANISSIM"
    if len(body) < 60 and "משיב הרוח" in body:
        return "MASHIV_HARUACH"
    if len(body) < 40 and "מוריד הטל" in body:
        return "MORID_HATAL"
    if len(body) < 80 and "ותן טל ומטר" in body:
        return "VTEN_TAL_UMATAR"
    if len(body) < 60 and "ותן ברכה" in body:
        return "VTEN_BRACHA"
    if body.startswith("אבינו מלכנו"):
        return None
    for phrase in ("זכרנו לחיים", "מי כמוך אב הרחמים", "מי כמוך אב הרחמן", "וכתוב לחיים", "בספר חיים"):
        if near_start(body, phrase, 20):
            return "ASERET_YEMEI_TESHUVA"
    if len(body) < 60 and re.search(r"^ברוך אתה " + DIVINE_NAME + r" המלך (הקדוש|המשפט)", body):
        return "ASERET_YEMEI_TESHUVA"
    if near_start(body, "עננו", 10) and "ביום צום" in body[:80]:
        return "FAST_DAY"
    if re.match(r"^לדוד " + DIVINE_NAME + r" אורי", body):
        return "LEDAVID"
    return None


def section_condition(title, title_en, ancestors, tefilla):
    name = markup.normalize_for_match(title)
    english = (title_en or "").lower()
    ancestor_text = " ".join(ancestors).lower()
    if "kaddish" in english or "קדיש" in name:
        return None
    if "תחנון" in name or "נפילת אפ" in name or "tachanun" in english:
        return "TACHANUN"
    if "אבינו מלכנו" in name or "avinu malk" in english:
        return "AVINU_MALKENU"
    if "והוא רחום" in name or "monday" in english:
        return "VEHU_RACHUM" if tefilla == "SHACHARIT" else None
    if "לשני וחמישי" in name:
        return "VEHU_RACHUM" if tefilla == "SHACHARIT" else None
    if "tachanun" in ancestor_text:
        return "TACHANUN"
    if re.search(r"(^| )(ה|ל|ב)?עומר( |$)", name) or re.search(r"\bomer\b", english):
        return "OMER"
    if name == "הלל" or "hallel" in english:
        return "HALLEL"
    if re.match(r"^לדוד( " + DIVINE_NAME + r")?$", name):
        return "LEDAVID"
    if "ברכי נפשי" in name or "barchi nafshi" in english:
        return "ROSH_CHODESH"
    if "vidui" in english and "13" in english:
        return "TACHANUN"
    return None


def avinu_malkenu_runs(bodies, minimum=5):
    tagged = set()
    index = 0
    while index < len(bodies):
        if bodies[index].startswith("אבינו מלכנו"):
            end = index
            while end < len(bodies) and bodies[end].startswith("אבינו מלכנו"):
                end += 1
            if end - index >= minimum:
                tagged.update(range(index, end))
            index = end
        else:
            index += 1
    return tagged


FORGOT = re.compile(r"^(ו?אם |ו?בכל השנה אם |הטועה |ו?טעה |ו?שכח |ו?אם טעה )|^(ו?אם )?(לא אמר|שכח|טעה)")
NOTE_SUBJECTS = (
    (("זכרנו", "מי כמוך", "וכתוב", "בספר חיים", "המלך הקדוש", "המלך המשפט"), "ASERET_YEMEI_TESHUVA"),
    (("יעלה ויבא", "יעלה ויבוא"), "YAALEH_VEYAVO"),
    (("על הנסים", "על הניסים"), "AL_HANISSIM"),
    (("משיב הרוח",), "MASHIV_HARUACH"),
    (("מוריד הטל",), "MORID_HATAL"),
    (("טל ומטר",), "VTEN_TAL_UMATAR"),
    (("עננו",), "FAST_DAY"),
)
RELATED = {
    "ASERET_YEMEI_TESHUVA": {"ASERET_YEMEI_TESHUVA"},
    "YAALEH_VEYAVO": {"YAALEH_VEYAVO", "ROSH_CHODESH", "CHOL_HAMOED", "SUKKOT"},
    "AL_HANISSIM": {"AL_HANISSIM", "AL_HANISSIM_CHANUKA", "AL_HANISSIM_PURIM"},
    "MASHIV_HARUACH": {"MASHIV_HARUACH"},
    "MORID_HATAL": {"MORID_HATAL"},
    "VTEN_TAL_UMATAR": {"VTEN_TAL_UMATAR"},
    "FAST_DAY": {"FAST_DAY"},
}


def halacha_note_condition(text, neighbour_conditions):
    if not FORGOT.search(text[:40]):
        return None
    head = text[:120]
    for phrases, condition in NOTE_SUBJECTS:
        if any(phrase in head for phrase in phrases):
            if RELATED[condition] & set(neighbour_conditions):
                return condition
            return None
    return None
