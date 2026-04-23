class LocationModel {
  final String name;
  final String? state;
  final String country;
  final double latitude;
  final double longitude;

  LocationModel({
    required this.name,
    this.state,
    required this.country,
    required this.latitude,
    required this.longitude,
  });

  // For Open-Meteo direct/forward geocoding
  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      name: json['name'] ?? '',
      state: json['admin1'] ?? json['admin2'],
      country: json['country'] ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  // For OpenMeteo reverse geocoding
  factory LocationModel.fromReverseJson(Map<String, dynamic> json) {
    return LocationModel(
      name: json['name'] ?? '',
      state: json['admin1'] ?? json['admin2'],
      country: json['country'] ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
    );
  }

  // (zip code search)
  factory LocationModel.fromNominatimJson(Map<String, dynamic> json) {
    return LocationModel(
      name: json['display_name']?.split(',')[0] ?? '',
      state: json['state'] ?? json['county'] ?? '',
      country: json['address']['country'] ?? '',
      latitude: double.parse(json['lat']),
      longitude: double.parse(json['lon']),
    );
  }

  String get displayName {
    if (state != null && state!.isNotEmpty) {
      return '$name, $state, $country';
    }
    return '$name, $country';
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'state': state,
      'country': country,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  @override
  String toString() => displayName;
}