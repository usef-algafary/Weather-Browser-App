import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/location_model.dart';
import '../api/api_constant.dart';

class GeocodingService {

  Future<List<LocationModel>> searchLocation(String query) async {
    if (query.isEmpty) {
      return [];
    }

    try {
      final url = Uri.parse(
        '${ApiConstant.geocodingBaseUrl}/search?name=$query&count=15&language=en&format=json',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['results'] == null || (data['results'] as List).isEmpty) {
          // If no results, try alternative search
          return await _searchAlternative(query);
        }

        final List<dynamic> results = data['results'];
        return results.map((json) {
          return LocationModel(
            name: json['name']?.toString() ?? '',
            state: json['admin1']?.toString() ?? json['admin2']?.toString(),
            country: json['country']?.toString() ?? '',
            latitude: (json['latitude'] as num).toDouble(),
            longitude: (json['longitude'] as num).toDouble(),
          );
        }).toList();
      } else {
        return await _searchAlternative(query);
      }
    } catch (e) {
      return await _searchAlternative(query);
    }
  }

  // Alternative search using Nominatim (OpenStreetMap)
  Future<List<LocationModel>> _searchAlternative(String query) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$query&format=json&addressdetails=1&limit=10',
      );

      final response = await http.get(url, headers: {
        'User-Agent': 'WeatherBrowserApp/1.0',
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        if (data.isEmpty) {
          return [];
        }

        return data.map((item) {
          final address = item['address'] as Map<String, dynamic>? ?? {};
          return LocationModel(
            name: _extractName(item, address),
            state: address['state']?.toString() ?? address['county']?.toString() ?? '',
            country: address['country']?.toString() ?? '',
            latitude: double.parse(item['lat'].toString()),
            longitude: double.parse(item['lon'].toString()),
          );
        }).toList();
      } else {
        return [];
      }
    } catch (e) {
      print('Alternative search error: $e');
      return [];
    }
  }

  String _extractName(Map<String, dynamic> item, Map<String, dynamic> address) {
    if (address['city'] != null) return address['city'].toString();
    if (address['town'] != null) return address['town'].toString();
    if (address['village'] != null) return address['village'].toString();
    if (address['municipality'] != null) return address['municipality'].toString();
    if (address['county'] != null) return address['county'].toString();
    if (address['state'] != null) return address['state'].toString();

    final displayName = item['display_name']?.toString() ?? '';
    if (displayName.contains(',')) {
      return displayName.split(',').first;
    }
    return displayName;
  }

  Future<LocationModel?> getLocationByCoordinates(
      double latitude,
      double longitude,
      ) async {
    try {
      final url = Uri.parse(
        '${ApiConstant.geocodingBaseUrl}/reverse?latitude=$latitude&longitude=$longitude&language=en',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['results'] == null || (data['results'] as List).isEmpty) {
          return null;
        }

        final result = (data['results'] as List).first;
        return LocationModel(
          name: result['name']?.toString() ?? '',
          state: result['admin1']?.toString() ?? result['admin2']?.toString(),
          country: result['country']?.toString() ?? '',
          latitude: latitude,
          longitude: longitude,
        );
      } else {
        return null;
      }
    } catch (e) {
      print('Reverse geocoding error: $e');
      return null;
    }
  }

  /// Search by zip code
  Future<LocationModel?> searchByZipCode(
      String zipCode,
      String countryCode,
      ) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?postalcode=$zipCode&country=$countryCode&format=json&limit=1',
      );

      final response = await http.get(url, headers: {
        'User-Agent': 'WeatherBrowserApp/1.0',
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        if (data.isEmpty) {
          return null;
        }

        final result = data[0];
        final address = result['address'] as Map<String, dynamic>? ?? {};
        return LocationModel(
          name: _extractName(result, address),
          state: address['state']?.toString() ?? address['county']?.toString() ?? '',
          country: address['country']?.toString() ?? '',
          latitude: double.parse(result['lat'].toString()),
          longitude: double.parse(result['lon'].toString()),
        );
      } else {
        return null;
      }
    } catch (e) {
      print('Zip code search error: $e');
      return null;
    }
  }
}