import 'civil_time.dart';
import 'davening_location.dart';

enum CityPreset {
  jerusalem('JERUSALEM', 'Jerusalem', 31.778, 35.235, 754.0, 'Asia/Jerusalem', true),
  telAviv('TEL_AVIV', 'Tel Aviv', 32.085, 34.782, 5.0, 'Asia/Jerusalem', true),
  haifa('HAIFA', 'Haifa', 32.794, 34.989, 15.0, 'Asia/Jerusalem', true),
  beerSheva('BEER_SHEVA', 'Beer Sheva', 31.252, 34.791, 279.0, 'Asia/Jerusalem', true),
  bneiBrak('BNEI_BRAK', 'Bnei Brak', 32.081, 34.834, 20.0, 'Asia/Jerusalem', true),
  petachTikva('PETACH_TIKVA', 'Petach Tikva', 32.089, 34.887, 51.0, 'Asia/Jerusalem', true),
  modiin('MODIIN', 'Modiin', 31.898, 35.011, 230.0, 'Asia/Jerusalem', true),
  beitShemesh('BEIT_SHEMESH', 'Beit Shemesh', 31.744, 34.989, 300.0, 'Asia/Jerusalem', true),
  tzfat('TZFAT', 'Tzfat (Safed)', 32.965, 35.497, 834.0, 'Asia/Jerusalem', true),
  tiberias('TIBERIAS', 'Tiberias', 32.792, 35.531, -200.0, 'Asia/Jerusalem', true),
  ashdod('ASHDOD', 'Ashdod', 31.802, 34.644, 19.0, 'Asia/Jerusalem', true),
  eilat('EILAT', 'Eilat', 29.558, 34.951, 12.0, 'Asia/Jerusalem', true),
  newYork('NEW_YORK', 'New York (Brooklyn)', 40.650, -73.949, 10.0, 'America/New_York', false),
  lakewood('LAKEWOOD', 'Lakewood, NJ', 40.096, -74.218, 30.0, 'America/New_York', false),
  monsey('MONSEY', 'Monsey, NY', 41.114, -74.069, 150.0, 'America/New_York', false),
  baltimore('BALTIMORE', 'Baltimore', 39.290, -76.612, 20.0, 'America/New_York', false),
  boston('BOSTON', 'Boston', 42.360, -71.059, 43.0, 'America/New_York', false),
  philadelphia('PHILADELPHIA', 'Philadelphia', 39.953, -75.165, 12.0, 'America/New_York', false),
  miami('MIAMI', 'Miami', 25.762, -80.192, 2.0, 'America/New_York', false),
  chicago('CHICAGO', 'Chicago', 41.878, -87.630, 181.0, 'America/Chicago', false),
  cleveland('CLEVELAND', 'Cleveland', 41.499, -81.694, 199.0, 'America/New_York', false),
  detroit('DETROIT', 'Detroit', 42.331, -83.046, 183.0, 'America/Detroit', false),
  denver('DENVER', 'Denver', 39.739, -104.990, 1609.0, 'America/Denver', false),
  losAngeles('LOS_ANGELES', 'Los Angeles', 34.052, -118.244, 71.0, 'America/Los_Angeles', false),
  toronto('TORONTO', 'Toronto', 43.653, -79.383, 76.0, 'America/Toronto', false),
  montreal('MONTREAL', 'Montreal', 45.501, -73.567, 36.0, 'America/Toronto', false),
  london('LONDON', 'London', 51.507, -0.128, 11.0, 'Europe/London', false),
  manchester('MANCHESTER', 'Manchester', 53.483, -2.244, 38.0, 'Europe/London', false),
  gateshead('GATESHEAD', 'Gateshead', 54.963, -1.603, 30.0, 'Europe/London', false),
  antwerp('ANTWERP', 'Antwerp', 51.221, 4.400, 8.0, 'Europe/Brussels', false),
  paris('PARIS', 'Paris', 48.857, 2.352, 35.0, 'Europe/Paris', false),
  amsterdam('AMSTERDAM', 'Amsterdam', 52.370, 4.895, -2.0, 'Europe/Amsterdam', false),
  zurich('ZURICH', 'Zurich', 47.377, 8.541, 408.0, 'Europe/Zurich', false),
  vienna('VIENNA', 'Vienna', 48.208, 16.373, 171.0, 'Europe/Vienna', false),
  budapest('BUDAPEST', 'Budapest', 47.498, 19.040, 96.0, 'Europe/Budapest', false),
  moscow('MOSCOW', 'Moscow', 55.756, 37.617, 156.0, 'Europe/Moscow', false),
  johannesburg('JOHANNESBURG', 'Johannesburg', -26.204, 28.047, 1753.0, 'Africa/Johannesburg', false),
  capeTown('CAPE_TOWN', 'Cape Town', -33.925, 18.424, 20.0, 'Africa/Johannesburg', false),
  durban('DURBAN', 'Durban', -29.858, 31.021, 8.0, 'Africa/Johannesburg', false),
  pretoria('PRETORIA', 'Pretoria', -25.747, 28.229, 1339.0, 'Africa/Johannesburg', false),
  buenosAires('BUENOS_AIRES', 'Buenos Aires', -34.604, -58.382, 25.0, 'America/Argentina/Buenos_Aires', false),
  saoPaulo('SAO_PAULO', 'São Paulo', -23.551, -46.633, 760.0, 'America/Sao_Paulo', false),
  rioDeJaneiro('RIO_DE_JANEIRO', 'Rio de Janeiro', -22.907, -43.173, 2.0, 'America/Sao_Paulo', false),
  mexicoCity('MEXICO_CITY', 'Mexico City', 19.433, -99.133, 2240.0, 'America/Mexico_City', false),
  panamaCity('PANAMA_CITY', 'Panama City', 8.983, -79.519, 6.0, 'America/Panama', false),
  melbourne('MELBOURNE', 'Melbourne', -37.814, 144.963, 31.0, 'Australia/Melbourne', false),
  sydney('SYDNEY', 'Sydney', -33.869, 151.209, 3.0, 'Australia/Sydney', false),
  perth('PERTH', 'Perth', -31.953, 115.857, 8.0, 'Australia/Perth', false),
  hongKong('HONG_KONG', 'Hong Kong', 22.319, 114.169, 8.0, 'Asia/Hong_Kong', false),
  singapore('SINGAPORE', 'Singapore', 1.352, 103.820, 15.0, 'Asia/Singapore', false),
  mumbai('MUMBAI', 'Mumbai', 19.076, 72.878, 11.0, 'Asia/Kolkata', false);

  const CityPreset(
    this.id,
    this.displayName,
    this.latitude,
    this.longitude,
    this.elevationMeters,
    this.timeZoneId,
    this.inIsrael,
  );

  final String id;
  final String displayName;
  final double latitude;
  final double longitude;
  final double elevationMeters;
  final String timeZoneId;
  final bool inIsrael;

  DaveningLocation toLocation() => DaveningLocation(
        description: displayName,
        latitude: latitude,
        longitude: longitude,
        elevationMeters: elevationMeters,
        timeZone: TimeZones.location(timeZoneId),
        inIsrael: inIsrael,
        cityPreset: this,
      );

  static CityPreset? fromId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final city in values) {
      if (city.id == id) return city;
    }
    return null;
  }
}
