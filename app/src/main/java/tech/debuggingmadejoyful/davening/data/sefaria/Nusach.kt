package tech.debuggingmadejoyful.davening.data.sefaria

/**
 * The prayer rites Sefaria carries as full siddurim. The built-in assets are Ashkenaz
 * only, so non-Ashkenaz nusachim are available only from the Sefaria source (with the
 * usual built-in fallback when a tefilla is unmapped or offline before first download).
 */
enum class Nusach(val siddurTitle: String, val displayName: String) {
    ASHKENAZ("Siddur Ashkenaz", "Ashkenaz"),
    SEFARD("Siddur Sefard", "Sefard"),
    EDOT_HAMIZRACH("Siddur Edot HaMizrach", "Edot HaMizrach")
}
