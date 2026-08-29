/// Represents a single "current weather" reading from Open-Meteo.
/// Also used to serialize/deserialize entries stored in SharedPreferences
/// so past readings can be looked up later.
class CurrentWeather {
  final double temperature; // °C
  final double apparentTemperature; // °C ("feels like")
  final int humidity; // %
  final double precipitation; // mm
  final int weatherCode; // WMO weather code
  final double windSpeed; // km/h
  final int windDirection; // degrees
  final DateTime time; // timestamp reported by the API
  final double daylightDuration; // hours (from daily.daylight_duration)

  CurrentWeather({
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.precipitation,
    required this.weatherCode,
    required this.windSpeed,
    required this.windDirection,
    required this.time,
    required this.daylightDuration,
  });

  /// Parses the raw JSON body returned directly by the Open-Meteo endpoint.
  /// Expects the "current" object plus "daily.daylight_duration[0]".
  factory CurrentWeather.fromApiJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    final daylightSeconds =
        (daily['daylight_duration'] as List<dynamic>)[0] as num;
    return CurrentWeather(
      temperature: (current['temperature_2m'] as num).toDouble(),
      apparentTemperature:
          (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      precipitation: (current['precipitation'] as num).toDouble(),
      weatherCode: (current['weather_code'] as num).toInt(),
      windSpeed: (current['wind_speed_10m'] as num).toDouble(),
      windDirection: (current['wind_direction_10m'] as num).toInt(),
      time: DateTime.parse(current['time'] as String),
      daylightDuration: daylightSeconds.toDouble() / 3600.0,
    );
  }

  /// Used when reading a saved entry back out of SharedPreferences.
  factory CurrentWeather.fromStorageJson(Map<String, dynamic> json) {
    return CurrentWeather(
      temperature: (json['temperature'] as num).toDouble(),
      apparentTemperature: (json['apparentTemperature'] as num).toDouble(),
      humidity: (json['humidity'] as num).toInt(),
      precipitation: (json['precipitation'] as num).toDouble(),
      weatherCode: (json['weatherCode'] as num).toInt(),
      windSpeed: (json['windSpeed'] as num).toDouble(),
      windDirection: (json['windDirection'] as num).toInt(),
      time: DateTime.parse(json['time'] as String),
      daylightDuration: (json['daylightDuration'] as num? ?? 0).toDouble(),
    );
  }

  /// Used when writing an entry into SharedPreferences.
  Map<String, dynamic> toStorageJson() => {
        'temperature': temperature,
        'apparentTemperature': apparentTemperature,
        'humidity': humidity,
        'precipitation': precipitation,
        'weatherCode': weatherCode,
        'windSpeed': windSpeed,
        'windDirection': windDirection,
        'time': time.toIso8601String(),
        'daylightDuration': daylightDuration,
      };

  /// Natural-language forecast sentence derived from WMO weather_code.
  String get description {
    if (weatherCode == 0) return 'Clear skies today.';
    if (weatherCode <= 3) return 'Mostly cloudy today.';
    if (weatherCode == 45 || weatherCode == 48) return 'Expect foggy weather today.';
    if (weatherCode >= 51 && weatherCode <= 57) return 'Expect light rain today.';
    if (weatherCode >= 61 && weatherCode <= 67) return 'Expect high rain today.';
    if (weatherCode >= 71 && weatherCode <= 77) return 'Expect snow today.';
    if (weatherCode >= 80 && weatherCode <= 82) return 'Expect high rain today.';
    if (weatherCode >= 85 && weatherCode <= 86) return 'Expect snow today.';
    if (weatherCode >= 95) return 'Thunderstorms expected today.';
    return 'Clear skies today.';
  }

  bool get isRainy =>
      (weatherCode >= 51 && weatherCode <= 67) ||
      (weatherCode >= 80 && weatherCode <= 82) ||
      weatherCode >= 95;
}

/// One hour's entry from the Open-Meteo hourly forecast.
class HourlyEntry {
  final DateTime time;
  final double temperature; // °C
  final int weatherCode; // WMO code

  HourlyEntry({
    required this.time,
    required this.temperature,
    required this.weatherCode,
  });

  factory HourlyEntry.fromJson(Map<String, dynamic> json) {
    return HourlyEntry(
      time: DateTime.parse(json['time'] as String),
      temperature: (json['temperature'] as num).toDouble(),
      weatherCode: (json['weatherCode'] as num).toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'time': time.toIso8601String(),
        'temperature': temperature,
        'weatherCode': weatherCode,
      };

  /// Human-readable time label: "Now" for the current hour, else "5 AM" style.
  String label(DateTime now) {
    final hourNow = DateTime(now.year, now.month, now.day, now.hour);
    final hourThis = DateTime(time.year, time.month, time.day, time.hour);
    if (hourThis == hourNow) return 'Now';
    final h = time.hour;
    final suffix = h < 12 ? 'AM' : 'PM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display $suffix';
  }
}