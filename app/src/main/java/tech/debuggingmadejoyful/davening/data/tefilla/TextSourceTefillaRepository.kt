package tech.debuggingmadejoyful.davening.data.tefilla

import kotlinx.coroutines.flow.first
import tech.debuggingmadejoyful.davening.data.preferences.PreferencesRepository
import tech.debuggingmadejoyful.davening.data.preferences.TextSource
import tech.debuggingmadejoyful.davening.data.sefaria.SefariaTefillaRepository

/**
 * Routes tefilla loading by the user's text-source preference. Sefaria is used only for
 * tefillot it carries; anything else — including any Sefaria failure (offline with no
 * cache yet, API error) — falls back to the bundled assets so the user always gets text.
 */
class TextSourceTefillaRepository(
    private val builtIn: TefillaRepository,
    private val sefaria: SefariaTefillaRepository,
    private val preferences: PreferencesRepository
) : TefillaRepository {

    override suspend fun getTefilla(type: TefillaType): Result<Tefilla> {
        val nusach = preferences.nusach.first()
        if (preferences.textSource.first() == TextSource.SEFARIA &&
            SefariaTefillaRepository.sefariaRefs(type, nusach) != null
        ) {
            val translation = preferences.sefariaTranslation.first()
            val result = sefaria.getTefilla(type, translation, nusach)
            if (result is Result.Success) return result
        }
        return builtIn.getTefilla(type)
    }
}
