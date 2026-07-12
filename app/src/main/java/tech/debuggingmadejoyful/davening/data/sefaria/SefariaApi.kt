package tech.debuggingmadejoyful.davening.data.sefaria

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.decodeFromJsonElement
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/** A non-200 Sefaria response; 404 means the ref exists in the index but has no text. */
class SefariaHttpException(val code: Int, url: String) :
    IOException("Sefaria API returned HTTP $code for $url")

/**
 * Minimal client for the Sefaria API (https://developers.sefaria.org). All calls are
 * blocking; callers are expected to be on Dispatchers.IO. Parsing is kept in pure
 * companion functions so it can be unit tested without a network.
 */
class SefariaApi {

    fun fetchIndex(title: String): SefariaIndexNode =
        parseIndex(get("$BASE_URL/v2/index/${encode(title)}"))

    fun fetchVersions(title: String): List<SefariaVersionInfo> =
        parseVersions(get("$BASE_URL/texts/versions/${encode(title)}"))

    /**
     * Fetches one leaf ref's text: the primary Hebrew source plus, when
     * [translationSelector] is non-empty, the requested translation
     * (`translation` for the default one, or `<language>|<versionTitle>`).
     */
    fun fetchLeafText(ref: String, translationSelector: String = ""): SefariaLeafText {
        var url = "$BASE_URL/v3/texts/${encode(ref)}?version=source&return_format=strip_only_footnotes"
        if (translationSelector.isNotEmpty()) url += "&version=${encode(translationSelector)}"
        return parseLeafText(get(url))
    }

    private fun get(url: String): String {
        val connection = URL(url).openConnection() as HttpURLConnection
        try {
            connection.connectTimeout = 15_000
            connection.readTimeout = 30_000
            connection.setRequestProperty("Accept", "application/json")
            if (connection.responseCode != HttpURLConnection.HTTP_OK) {
                throw SefariaHttpException(connection.responseCode, url)
            }
            return connection.inputStream.bufferedReader().readText()
        } finally {
            connection.disconnect()
        }
    }

    companion object {
        private const val BASE_URL = "https://www.sefaria.org/api"

        private val json = Json {
            ignoreUnknownKeys = true
            isLenient = true
        }

        private fun encode(value: String): String =
            URLEncoder.encode(value, Charsets.UTF_8.name()).replace("+", "%20")

        fun parseIndex(body: String): SefariaIndexNode {
            val schema = json.decodeFromString<JsonObject>(body)["schema"]
                ?: throw IOException("Sefaria index response has no schema")
            return json.decodeFromJsonElement<SefariaIndexNode>(schema)
        }

        fun parseVersions(body: String): List<SefariaVersionInfo> =
            json.decodeFromString<JsonArray>(body).map {
                json.decodeFromJsonElement<SefariaVersionInfo>(it)
            }

        fun parseLeafText(body: String): SefariaLeafText {
            val versions = json.decodeFromString<JsonObject>(body)["versions"]?.jsonArray
                ?: throw IOException("Sefaria texts response has no versions")
            val source = versions.map { it.jsonObject }
                .firstOrNull { it["isSource"]?.jsonPrimitive?.boolean == true }
                ?: throw IOException("Sefaria texts response has no source version")
            val translation = versions.map { it.jsonObject }
                .firstOrNull { it["isSource"]?.jsonPrimitive?.boolean == false }
            val hebrew = flattenText(source["text"])
            val translated = translation?.let { flattenText(it["text"]) } ?: emptyList()
            return SefariaLeafText(
                hebrew = hebrew,
                translation = hebrew.indices.map { translated.getOrNull(it) },
                hebrewVersionTitle = source["versionTitle"]?.jsonPrimitive?.content ?: "",
                translationVersionTitle = translation?.get("versionTitle")?.jsonPrimitive?.content
            )
        }

        /** Text is a string or a (possibly jagged) array of strings; flatten to paragraphs. */
        private fun flattenText(element: JsonElement?): List<String> = when (element) {
            null -> emptyList()
            is JsonPrimitive -> listOf(element.content)
            is JsonArray -> element.flatMap { flattenText(it) }
            else -> emptyList()
        }

        /**
         * Walks [root]'s children matching the comma-separated node titles in [ref].
         * Titles are compared trimmed — some Sefaria node titles carry stray whitespace.
         */
        fun findNode(root: SefariaIndexNode, ref: String): SefariaIndexNode? {
            var node = root
            for (part in ref.split(", ").drop(1)) {
                node = node.nodes.firstOrNull { it.title.trim() == part.trim() } ?: return null
            }
            return node
        }

        /** Collects the leaf refs under [node], whose own full ref is [baseRef]. */
        fun collectLeafRefs(node: SefariaIndexNode, baseRef: String): List<SefariaLeafRef> =
            if (node.nodes.isEmpty()) {
                listOf(SefariaLeafRef(ref = baseRef, title = node.title, heTitle = node.heTitle))
            } else {
                node.nodes.flatMap { collectLeafRefs(it, "$baseRef, ${it.title}") }
            }

        /**
         * Only versions whose license permits redistribution are offered: public domain,
         * CC0, and CC-BY(-SA). Excludes NC variants and versions with unknown licenses.
         */
        fun isPermissiveLicense(license: String): Boolean {
            val normalized = license.trim().lowercase()
            return normalized == "public domain" ||
                normalized == "cc0" ||
                (normalized.startsWith("cc-by") && !normalized.contains("nc"))
        }
    }
}
