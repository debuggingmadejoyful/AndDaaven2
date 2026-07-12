package tech.debuggingmadejoyful.davening.data.tefilla

data class Tefilla(
    val tefillaName: String,
    val sections: List<TefillaSection> = emptyList(),
    /** Short human-readable provenance shown unobtrusively at the end of the tefilla. */
    val sourceDescription: String? = null
)
