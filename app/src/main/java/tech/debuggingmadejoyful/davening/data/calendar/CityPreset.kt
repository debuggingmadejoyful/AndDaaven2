package tech.debuggingmadejoyful.davening.data.calendar

/**
 * Offline preset cities for the manual-location fallback in Preferences.
 * Coordinates/elevation feed sunrise-sunset (zmanim) calculations, so they
 * should be city-center approximations with real elevations.
 */
enum class CityPreset(
    val displayName: String,
    val latitude: Double,
    val longitude: Double,
    val elevationMeters: Double,
    val timeZoneId: String,
    val inIsrael: Boolean
) {
    // Israel
    JERUSALEM("Jerusalem", 31.778, 35.235, 754.0, "Asia/Jerusalem", true),
    TEL_AVIV("Tel Aviv", 32.085, 34.782, 5.0, "Asia/Jerusalem", true),
    HAIFA("Haifa", 32.794, 34.989, 15.0, "Asia/Jerusalem", true),
    BEER_SHEVA("Beer Sheva", 31.252, 34.791, 279.0, "Asia/Jerusalem", true),
    BNEI_BRAK("Bnei Brak", 32.081, 34.834, 20.0, "Asia/Jerusalem", true),
    PETACH_TIKVA("Petach Tikva", 32.089, 34.887, 51.0, "Asia/Jerusalem", true),
    MODIIN("Modiin", 31.898, 35.011, 230.0, "Asia/Jerusalem", true),
    BEIT_SHEMESH("Beit Shemesh", 31.744, 34.989, 300.0, "Asia/Jerusalem", true),
    TZFAT("Tzfat (Safed)", 32.965, 35.497, 834.0, "Asia/Jerusalem", true),
    TIBERIAS("Tiberias", 32.792, 35.531, -200.0, "Asia/Jerusalem", true),
    ASHDOD("Ashdod", 31.802, 34.644, 19.0, "Asia/Jerusalem", true),
    EILAT("Eilat", 29.558, 34.951, 12.0, "Asia/Jerusalem", true),

    // North America
    NEW_YORK("New York (Brooklyn)", 40.650, -73.949, 10.0, "America/New_York", false),
    LAKEWOOD("Lakewood, NJ", 40.096, -74.218, 30.0, "America/New_York", false),
    MONSEY("Monsey, NY", 41.114, -74.069, 150.0, "America/New_York", false),
    BALTIMORE("Baltimore", 39.290, -76.612, 20.0, "America/New_York", false),
    BOSTON("Boston", 42.360, -71.059, 43.0, "America/New_York", false),
    PHILADELPHIA("Philadelphia", 39.953, -75.165, 12.0, "America/New_York", false),
    MIAMI("Miami", 25.762, -80.192, 2.0, "America/New_York", false),
    CHICAGO("Chicago", 41.878, -87.630, 181.0, "America/Chicago", false),
    CLEVELAND("Cleveland", 41.499, -81.694, 199.0, "America/New_York", false),
    DETROIT("Detroit", 42.331, -83.046, 183.0, "America/Detroit", false),
    DENVER("Denver", 39.739, -104.990, 1609.0, "America/Denver", false),
    LOS_ANGELES("Los Angeles", 34.052, -118.244, 71.0, "America/Los_Angeles", false),
    TORONTO("Toronto", 43.653, -79.383, 76.0, "America/Toronto", false),
    MONTREAL("Montreal", 45.501, -73.567, 36.0, "America/Toronto", false),

    // Europe
    LONDON("London", 51.507, -0.128, 11.0, "Europe/London", false),
    MANCHESTER("Manchester", 53.483, -2.244, 38.0, "Europe/London", false),
    GATESHEAD("Gateshead", 54.963, -1.603, 30.0, "Europe/London", false),
    ANTWERP("Antwerp", 51.221, 4.400, 8.0, "Europe/Brussels", false),
    PARIS("Paris", 48.857, 2.352, 35.0, "Europe/Paris", false),
    AMSTERDAM("Amsterdam", 52.370, 4.895, -2.0, "Europe/Amsterdam", false),
    ZURICH("Zurich", 47.377, 8.541, 408.0, "Europe/Zurich", false),
    VIENNA("Vienna", 48.208, 16.373, 171.0, "Europe/Vienna", false),
    BUDAPEST("Budapest", 47.498, 19.040, 96.0, "Europe/Budapest", false),
    MOSCOW("Moscow", 55.756, 37.617, 156.0, "Europe/Moscow", false),

    // South Africa
    JOHANNESBURG("Johannesburg", -26.204, 28.047, 1753.0, "Africa/Johannesburg", false),
    CAPE_TOWN("Cape Town", -33.925, 18.424, 20.0, "Africa/Johannesburg", false),
    DURBAN("Durban", -29.858, 31.021, 8.0, "Africa/Johannesburg", false),
    PRETORIA("Pretoria", -25.747, 28.229, 1339.0, "Africa/Johannesburg", false),

    // South / Central America
    BUENOS_AIRES("Buenos Aires", -34.604, -58.382, 25.0, "America/Argentina/Buenos_Aires", false),
    SAO_PAULO("São Paulo", -23.551, -46.633, 760.0, "America/Sao_Paulo", false),
    RIO_DE_JANEIRO("Rio de Janeiro", -22.907, -43.173, 2.0, "America/Sao_Paulo", false),
    MEXICO_CITY("Mexico City", 19.433, -99.133, 2240.0, "America/Mexico_City", false),
    PANAMA_CITY("Panama City", 8.983, -79.519, 6.0, "America/Panama", false),

    // Australia / Asia
    MELBOURNE("Melbourne", -37.814, 144.963, 31.0, "Australia/Melbourne", false),
    SYDNEY("Sydney", -33.869, 151.209, 3.0, "Australia/Sydney", false),
    PERTH("Perth", -31.953, 115.857, 8.0, "Australia/Perth", false),
    HONG_KONG("Hong Kong", 22.319, 114.169, 8.0, "Asia/Hong_Kong", false),
    SINGAPORE("Singapore", 1.352, 103.820, 15.0, "Asia/Singapore", false),
    MUMBAI("Mumbai", 19.076, 72.878, 11.0, "Asia/Kolkata", false)
}
