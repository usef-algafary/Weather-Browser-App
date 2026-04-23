import 'package:flutter/material.dart';
import '../services/geocoding_service.dart';
import '../models/location_model.dart';
import '../services/weather_service.dart';
import '../services/firestore_service.dart';

class SearchScreen extends StatefulWidget {
  final GeocodingService geocodingService;
  final WeatherService weatherService;
  final FirestoreService firestoreService;
  final Function(LocationModel) onLocationSelected;

  const SearchScreen({
    Key? key,
    required this.geocodingService,
    required this.weatherService,
    required this.firestoreService,
    required this.onLocationSelected,
  }) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search City'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () async {
              final location = await showSearch<LocationModel?>(
                context: context,
                delegate: CitySearchDelegate(
                  geocodingService: widget.geocodingService,
                  weatherService: widget.weatherService,
                  firestoreService: widget.firestoreService,
                  onLocationSelected: widget.onLocationSelected,
                ),
              );

              if (location != null) {
                widget.onLocationSelected(location);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Search for cities worldwide',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the search icon above',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }
}

class CitySearchDelegate extends SearchDelegate<LocationModel?> {
  final GeocodingService geocodingService;
  final WeatherService weatherService;
  final FirestoreService firestoreService;
  final Function(LocationModel) onLocationSelected;

  CitySearchDelegate({
    required this.geocodingService,
    required this.weatherService,
    required this.firestoreService,
    required this.onLocationSelected,
  });

  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          if (query.isEmpty) {
            close(context, null);
          } else {
            query = '';
            showSuggestions(context);
          }
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return FutureBuilder<List<LocationModel>>(
      future: geocodingService.searchLocation(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'Error: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_off, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'No results found for "$query"',
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try searching for another city or country',
                  style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                ),
              ],
            ),
          );
        }

        final results = snapshot.data!;

        // Save to Firestore
        if (query.isNotEmpty) {
          firestoreService.saveSearch(query);
        }

        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) {
            final location = results[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.location_on, color: Colors.blue),
                ),
                title: Text(
                  location.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (location.state != null && location.state!.isNotEmpty)
                      Text(location.state!),
                    Text(
                      location.country,
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  onLocationSelected(location);
                  close(context, location);
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    // If query is empty, show recent searches
    if (query.isEmpty) {
      return FutureBuilder<List<String>>(
        future: firestoreService.getRecentSearches(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          List<String> suggestions = [];

          if (snapshot.hasData && snapshot.data!.isNotEmpty) {
            suggestions = snapshot.data!;
          } else {
            suggestions = weatherService.getQuickAccessCities();
          }

          if (suggestions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'Search for any city or country',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start typing to search...',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: suggestions.length,
            itemBuilder: (context, index) {
              final suggestion = suggestions[index];
              return ListTile(
                leading: Icon(
                  snapshot.hasData ? Icons.history : Icons.location_city,
                  color: Colors.blue,
                ),
                title: Text(suggestion),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  query = suggestion;
                  showResults(context);
                },
              );
            },
          );
        },
      );
    }

    return FutureBuilder<List<LocationModel>>(
      future: geocodingService.searchLocation(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'Error searching',
                  style: const TextStyle(color: Colors.red),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.search_off, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'No results for "$query"',
                  style: const TextStyle(fontSize: 18, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        final results = snapshot.data!;

        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) {
            final location = results[index];
            return ListTile(
              leading: const Icon(Icons.location_on, color: Colors.blue),
              title: Text(location.name),
              subtitle: Text(location.country),
              onTap: () {
                query = location.displayName;
                showResults(context);
              },
            );
          },
        );
      },
    );
  }

  @override
  String get searchFieldLabel => 'Search for a city or country...';

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: theme.textTheme.bodyMedium!.copyWith(color: Colors.grey),
        border: InputBorder.none,
      ),
    );
  }
}