package tech.debuggingmadejoyful.davening.data.tefilla

data class Tefilla(
    val tefillaName: String,
    val sections: List<TefillaSection> = emptyList()
)
