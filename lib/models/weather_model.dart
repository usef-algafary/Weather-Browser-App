import 'package:flutter/material.dart';

class WeatherModel {
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final double precipitation;
  final int weatherCode;
  final String cityName;
  final double tempMax;
  final double tempMin;
  final int airPressure;
  final String windDirection;
  final double visibility;
  final List<HourlyWeather>? hourlyForecast;
  final List<DailyWeather>? dailyForecast;

  WeatherModel({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
    required this.weatherCode,
    required this.cityName,
    required this.tempMax,
    required this.tempMin,
    required this.airPressure,
    required this.windDirection,
    required this.visibility,
    this.hourlyForecast,
    this.dailyForecast,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json, String city) {
    final current = json['current'];
    final daily = json['daily'];

    // hourly forecast
    List<HourlyWeather> hourly = [];
    if (json['hourly'] != null) {
      final hourlyData = json['hourly'];
      final times = hourlyData['time'] as List;
      final temps = hourlyData['temperature_2m'] as List;
      final codes = hourlyData['weather_code'] as List;

      for (int i = 0; i < (times.length > 24 ? 24 : times.length); i++) {
        hourly.add(HourlyWeather(
          time: DateTime.parse(times[i]),
          temperature: temps[i].toDouble(),
          weatherCode: codes[i],
        ));
      }
    }

    // daily forecast
    List<DailyWeather> dailyList = [];
    if (daily != null) {
      final times = daily['time'] as List;
      final maxTemps = daily['temperature_2m_max'] as List;
      final minTemps = daily['temperature_2m_min'] as List;
      final codes = daily['weather_code'] as List;

      for (int i = 0; i < (times.length > 7 ? 7 : times.length); i++) {
        dailyList.add(DailyWeather(
          date: DateTime.parse(times[i]),
          tempMax: maxTemps[i].toDouble(),
          tempMin: minTemps[i].toDouble(),
          weatherCode: codes[i],
        ));
      }
    }

    return WeatherModel(
      temperature: current['temperature_2m'].toDouble(),
      feelsLike: current['apparent_temperature'].toDouble(),
      humidity: current['relative_humidity_2m'],
      windSpeed: current['wind_speed_10m'].toDouble(),
      precipitation: current['precipitation'].toDouble(),
      weatherCode: current['weather_code'],
      cityName: city,
      tempMax: daily != null ? daily['temperature_2m_max'][0].toDouble() : current['temperature_2m'].toDouble(),
      tempMin: daily != null ? daily['temperature_2m_min'][0].toDouble() : current['temperature_2m'].toDouble(),
      airPressure: current['surface_pressure']?.toInt() ?? 1013,
      visibility: current['visibility']?.toDouble() ?? 10.0,
      windDirection: _getWindDirection(current['wind_direction_10m']?.toDouble() ?? 0),
      hourlyForecast: hourly,
      dailyForecast: dailyList,
    );
  }

  static String _getWindDirection(double degrees) {
    if (degrees >= 337.5 || degrees < 22.5) return 'N';
    if (degrees >= 22.5 && degrees < 67.5) return 'NE';
    if (degrees >= 67.5 && degrees < 112.5) return 'E';
    if (degrees >= 112.5 && degrees < 157.5) return 'SE';
    if (degrees >= 157.5 && degrees < 202.5) return 'S';
    if (degrees >= 202.5 && degrees < 247.5) return 'SW';
    if (degrees >= 247.5 && degrees < 292.5) return 'W';
    return 'NW';
  }

  String getWeatherDescription() {
    // WMO Weather interpretation codes (WW)
    switch (weatherCode) {
      case 0:
        return 'Clear sky';
      case 1:
        return 'Mainly clear';
      case 2:
        return 'Partly cloudy';
      case 3:
        return 'Overcast';
      case 45:
      case 48:
        return 'Fog';
      case 51:
      case 53:
      case 55:
        return 'Drizzle';
      case 56:
      case 57:
        return 'Freezing Drizzle';
      case 61:
      case 63:
      case 65:
        return 'Rain';
      case 66:
      case 67:
        return 'Freezing Rain';
      case 71:
      case 73:
      case 75:
        return 'Snow fall';
      case 77:
        return 'Snow grains';
      case 80:
      case 81:
      case 82:
        return 'Rain showers';
      case 85:
      case 86:
        return 'Snow showers';
      case 95:
        return 'Thunderstorm';
      case 96:
      case 99:
        return 'Thunderstorm with hail';
      default:
        return 'Unknown';
    }
  }

  String getShortDescription() {
    if (weatherCode == 0) return 'Sunny';
    if (weatherCode <= 3) return 'Partly cloudy';
    if (weatherCode <= 48) return 'Cloudy';
    if (weatherCode <= 67) return 'Rainy';
    if (weatherCode <= 77) return 'Snowy';
    return 'Stormy';
  }

  IconData getWeatherIcon() {
    final hour = DateTime.now().hour;
    final isDayTime = hour >= 6 && hour < 18;

    if (weatherCode == 0) return isDayTime ? Icons.wb_sunny : Icons.nightlight;
    if (weatherCode <= 3) return isDayTime ? Icons.wb_cloudy : Icons.cloud;
    if (weatherCode <= 48) return Icons.cloud;
    if (weatherCode <= 67) return Icons.umbrella;
    if (weatherCode <= 77) return Icons.ac_unit;
    return Icons.thunderstorm;
  }

  // Calculate UV Index based on weather and time
  int getUvIndex() {
    final hour = DateTime.now().hour;
    final isDayTime = hour >= 6 && hour < 18;
    final isNoon = hour >= 11 && hour <= 15;

    // Clear skies = higher UV
    if (weatherCode == 0) {
      if (isNoon) return 8;
      if (isDayTime) return 5;
      return 0; // Night
    }

    // Partly cloudy
    if (weatherCode <= 3) {
      if (isDayTime) return 3;
      return 0;
    }

    // Cloudy/rainy/snowy
    if (isDayTime) return 1;
    return 0;
  }

  String getUvDescription() {
    final uv = getUvIndex();
    if (uv == 0) return 'Night';
    if (uv <= 2) return 'Low';
    if (uv <= 5) return 'Moderate';
    if (uv <= 7) return 'High';
    if (uv <= 10) return 'Very High';
    return 'Extreme';
  }

  String getUvDisplay() {
    final uv = getUvIndex();
    final desc = getUvDescription();
    return '$uv $desc';
  }

  int getAirQualityIndex() {
    if (weatherCode <= 1 && windSpeed > 10) return 25; // Good
    if (weatherCode <= 3 && windSpeed > 5) return 50; // Moderate
    if (humidity < 80) return 65; // Moderate
    if (weatherCode >= 45) return 80; // Unhealthy for sensitive
    return 90; // Unhealthy
  }

  String getAirQualityLabel() {
    final aqi = getAirQualityIndex();
    if (aqi <= 50) return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Unhealthy for Sensitive';
    return 'Unhealthy';
  }
}

class HourlyWeather {
  final DateTime time;
  final double temperature;
  final int weatherCode;

  HourlyWeather({
    required this.time,
    required this.temperature,
    required this.weatherCode,
  });

  String getTimeString() {
    return '${time.hour}:00';
  }

  IconData getIcon() {
    final hour = time.hour;
    final isDayTime = hour >= 6 && hour < 18;

    if (weatherCode == 0) return isDayTime ? Icons.wb_sunny : Icons.nightlight;
    if (weatherCode <= 3) return isDayTime ? Icons.wb_cloudy : Icons.cloud;
    if (weatherCode <= 48) return Icons.cloud;
    if (weatherCode <= 67) return Icons.umbrella;
    if (weatherCode <= 77) return Icons.ac_unit;
    return Icons.thunderstorm;
  }
}

class DailyWeather {
  final DateTime date;
  final double tempMax;
  final double tempMin;
  final int weatherCode;

  DailyWeather({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.weatherCode,
  });

  String getDayName() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(Duration(days: 1));
    final checkDate = DateTime(date.year, date.month, date.day);

    if (checkDate == today) return 'Today';
    if (checkDate == tomorrow) return 'Tomorrow';

    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return days[date.weekday % 7];
  }

  String getDescription() {
    if (weatherCode == 0) return 'Sunny';
    if (weatherCode <= 3) return 'Mostly sunny';
    if (weatherCode <= 48) return 'Cloudy';
    if (weatherCode <= 67) return 'Rainy';
    if (weatherCode <= 77) return 'Snowy';
    return 'Stormy';
  }

  IconData getIcon() {
    if (weatherCode == 0) return Icons.wb_sunny;
    if (weatherCode <= 3) return Icons.wb_cloudy;
    if (weatherCode <= 48) return Icons.cloud;
    if (weatherCode <= 67) return Icons.umbrella;
    if (weatherCode <= 77) return Icons.ac_unit;
    return Icons.thunderstorm;
  }
}