import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/weather_model.dart';
import '../models/location_model.dart';
import '../api/api_constant.dart';

class WeatherService {
  Future<WeatherModel> fetchWeatherByCoordinates(
      double latitude,
      double longitude,
      String cityName,
      ) async {
    try {
      final url = Uri.parse(
        '${ApiConstant.weatherBaseUrl}?latitude=$latitude&longitude=$longitude'
            '&current=temperature_2m,relative_humidity_2m,apparent_temperature,'
            'precipitation,weather_code,wind_speed_10m,wind_direction_10m,'
            'surface_pressure,visibility'
            '&hourly=temperature_2m,weather_code'
            '&daily=temperature_2m_max,temperature_2m_min,weather_code,'
            'precipitation_sum'
            '&timezone=auto&forecast_days=7',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return WeatherModel.fromJson(data, cityName);
      } else {
        throw Exception('Failed to load weather data: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching weather: $e');
    }
  }

  // Fetch weather data using LocationModel
  Future<WeatherModel> fetchWeatherByLocation(LocationModel location) async {
    return fetchWeatherByCoordinates(
      location.latitude,
      location.longitude,
      location.displayName,
    );
  }

  // Predefined cities for quick access
  static const Map<String, Map<String, double>> quickAccessCities = {
    'Cairo': {'lat': 30.0444, 'lon': 31.2357},
    'Alexandria': {'lat': 31.2001, 'lon': 29.9187},
    'London': {'lat': 51.5074, 'lon': -0.1278},
    'New York': {'lat': 40.7128, 'lon': -74.0060},
    'Tokyo': {'lat': 35.6762, 'lon': 139.6503},
    'Paris': {'lat': 48.8566, 'lon': 2.3522},
    'Dubai': {'lat': 25.2048, 'lon': 55.2708},
    'Sydney': {'lat': -33.8688, 'lon': 151.2093},
  };

  // Fetch weather for predefined cities
  Future<WeatherModel> fetchWeather(String cityName) async {
    final coords = quickAccessCities[cityName];
    if (coords == null) {
      throw Exception('City not found in quick access list');
    }

    return fetchWeatherByCoordinates(
      coords['lat']!,
      coords['lon']!,
      cityName,
    );
  }

  // Fetch weather for ANY city using coordinates
  Future<WeatherModel> fetchWeatherByCityName(String cityName) async {
    try {
      final geocodingUrl = Uri.parse(
        '${ApiConstant.geocodingBaseUrl}/search?name=$cityName&count=1&language=en&format=json',
      );

      final geocodingResponse = await http.get(geocodingUrl);

      if (geocodingResponse.statusCode == 200) {
        final geocodingData = json.decode(geocodingResponse.body);

        if (geocodingData['results'] == null || (geocodingData['results'] as List).isEmpty) {
          throw Exception('City not found: $cityName');
        }

        final result = (geocodingData['results'] as List).first;
        final lat = (result['latitude'] as num).toDouble();
        final lon = (result['longitude'] as num).toDouble();
        final name = result['name']?.toString() ?? cityName;
        final state = result['admin1']?.toString() ?? result['admin2']?.toString();
        final country = result['country']?.toString() ?? '';

        String displayName = name;
        if (state != null && state.isNotEmpty) {
          displayName = '$name, $state';
        }
        if (country.isNotEmpty) {
          displayName = '$displayName, $country';
        }

        // Now fetch weather with these coordinates
        return fetchWeatherByCoordinates(lat, lon, displayName);
      } else {
        throw Exception('Failed to find city: ${geocodingResponse.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching weather for $cityName: $e');
    }
  }

  // Get list of quick access cities
  List<String> getQuickAccessCities() {
    return quickAccessCities.keys.toList();
  }
}