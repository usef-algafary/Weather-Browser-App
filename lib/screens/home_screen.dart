import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/weather_model.dart';
import '../models/location_model.dart';
import '../services/weather_service.dart';
import '../services/geocoding_service.dart';
import '../services/storage_service.dart';
import '../services/firestore_service.dart';
import '../widgets/app_drawer.dart';
import '../providers/theme_provider.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final WeatherService _weatherService = WeatherService();
  final GeocodingService _geocodingService = GeocodingService();
  final StorageService _storageService = StorageService();
  late FirestoreService _firestoreService;

  WeatherModel? weatherData;
  bool isLoading = false;
  List<String> favorites = [];
  String currentCity = 'Cairo';
  LocationModel? currentLocation;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _firestoreService = Provider.of<FirestoreService>(
      context,
      listen: false,
    );
    _loadFavorites();
    _fetchWeatherForCity(currentCity);
    _testFirebase();
  }

  Future<void> _testFirebase() async {
    try {
      await _firestoreService.testConnection();
    } catch (e) {
      print('Firebase test error: $e');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    try {
      final cloudFavorites = await _firestoreService.getFavorites();
      if (cloudFavorites.isNotEmpty) {
        setState(() {
          favorites = cloudFavorites;
        });
        return;
      }
    } catch (e) {
      print('Could not load favorites from Firestore: $e');
    }

    final localFavorites = await _storageService.loadFavorites();
    setState(() {
      favorites = localFavorites;
    });
  }

  Future<void> _fetchWeatherForCity(String city) async {
    setState(() {
      isLoading = true;
    });

    try {
      WeatherModel weather;

      try {
        weather = await _weatherService.fetchWeatherByCityName(city);
      } catch (e) {
        weather = await _weatherService.fetchWeather(city);
      }

      if (mounted) {
        setState(() {
          weatherData = weather;
          currentCity = city;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _fetchWeatherByLocation(LocationModel location) async {
    setState(() {
      isLoading = true;
      currentLocation = location;
    });

    try {
      // Save search to Firestore
      await _firestoreService.saveSearch(location.displayName);

      final weather = await _weatherService.fetchWeatherByLocation(location);
      if (mounted) {
        setState(() {
          weatherData = weather;
          currentCity = location.displayName;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _addToFavorites() async {
    if (currentCity.isNotEmpty && !favorites.contains(currentCity)) {
      final newFavorites = [...favorites, currentCity];

      try {
        await _firestoreService.saveFavorites(newFavorites);
        final success = await _storageService.addFavorite(currentCity);

        if (success && mounted) {
          setState(() {
            favorites = newFavorites;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$currentCity added to favorites'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        print('Error saving favorite: $e');
        final localSuccess = await _storageService.addFavorite(currentCity);
        if (localSuccess && mounted) {
          setState(() {
            favorites.add(currentCity);
          });
        }
      }
    } else if (mounted && favorites.contains(currentCity)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$currentCity is already in favorites'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Future<void> _removeFavorite(String city) async {
    final newFavorites = List<String>.from(favorites)..remove(city);

    try {
      // Update Firestore
      await _firestoreService.saveFavorites(newFavorites);
      final success = await _storageService.removeFavorite(city);
      if (success && mounted) {
        setState(() {
          favorites = newFavorites;
        });
      }
    } catch (e) {
      print('Error removing favorite: $e');
      final localSuccess = await _storageService.removeFavorite(city);
      if (localSuccess && mounted) {
        setState(() {
          favorites.remove(city);
        });
      }
    }
  }

  void _showQuickAccessDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final quickCities = _weatherService.getQuickAccessCities();
        return AlertDialog(
          title: const Text('Quick Access Cities'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: quickCities.length,
              itemBuilder: (context, index) {
                final city = quickCities[index];
                return ListTile(
                  leading: const Icon(Icons.location_city, color: Colors.blue),
                  title: Text(city),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    _fetchWeatherForCity(city);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openSearchScreen() async {
    // Directly use showSearch for better integration
    final location = await showSearch<LocationModel?>(
      context: context,
      delegate: CitySearchDelegate(
        geocodingService: _geocodingService,
        weatherService: _weatherService,
        firestoreService: _firestoreService,
        onLocationSelected: (location) {
          _fetchWeatherByLocation(location);
        },
      ),
    );

    if (location != null) {
      _fetchWeatherByLocation(location);
    }
  }

  void _showFavoritesDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.favorite, color: Colors.red),
              SizedBox(width: 8),
              Text('Favorite Cities'),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: favorites.isEmpty
                ? const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_border, size: 48, color: Colors.grey),
                  SizedBox(height: 8),
                  Text(
                    'No favorites yet',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              itemCount: favorites.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: const Icon(Icons.location_on, color: Colors.blue),
                    title: Text(favorites[index]),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        _removeFavorite(favorites[index]);
                        Navigator.pop(context);
                        if (favorites.isNotEmpty) {
                          _showFavoritesDialog();
                        }
                      },
                    ),
                    onTap: () async {
                      try {
                        await _fetchWeatherForCity(favorites[index]);
                        Navigator.pop(context);
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Cannot fetch weather for ${favorites[index]}'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = themeProvider.currentTheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: theme.appBarTheme.elevation,
        iconTheme: theme.appBarTheme.iconTheme,
        titleTextStyle: theme.appBarTheme.titleTextStyle,
        title: const Text('Weather Browser'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _openSearchScreen,
          ),
          IconButton(
            icon: const Icon(Icons.list),
            onPressed: _showQuickAccessDialog,
          ),
          IconButton(
            icon: Icon(
              favorites.contains(currentCity)
                  ? Icons.star
                  : Icons.star_border,
              color: favorites.contains(currentCity)
                  ? Colors.yellow
                  : theme.iconTheme.color,
            ),
            onPressed: _addToFavorites,
          ),
        ],
      ),
      drawer: AppDrawer(
        favorites: favorites,
        onFavoritesPressed: _showFavoritesDialog,
        onThemeToggle: () {
          themeProvider.toggleTheme();
        },
      ),
      body: isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: theme.primaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Loading weather data...',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      )
          : weatherData == null
          ? _buildEmptyState(theme)
          : RefreshIndicator(
        onRefresh: () async {
          if (currentLocation != null) {
            await _fetchWeatherByLocation(currentLocation!);
          } else {
            await _fetchWeatherForCity(currentCity);
          }
        },
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _buildHeader(theme),
              _buildMainWeather(theme),
              _buildHourlyForecast(theme, isDark),
              _buildDailyForecast(theme, isDark),
              _buildWeatherDetails(theme, isDark),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_off,
            size: 80,
            color: theme.disabledColor,
          ),
          const SizedBox(height: 16),
          Text(
            'No weather data available',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.search),
            label: const Text('Search City'),
            onPressed: _openSearchScreen,
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Icon(
            Icons.location_on,
            size: 20,
            color: theme.disabledColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              currentCity,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainWeather(ThemeData theme) {
    final now = DateTime.now();
    final dayName = DateFormat('EEE').format(now);

    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Text(
            '${weatherData!.temperature.toInt()}°',
            style: theme.textTheme.displayLarge,
          ),
          const SizedBox(height: 8),
          Text(
            weatherData!.getShortDescription(),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '$dayName ${weatherData!.tempMax.toInt()}° / ${weatherData!.tempMin.toInt()}°',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text(
            'Air quality: ${weatherData!.getAirQualityIndex()} - ${weatherData!.getAirQualityLabel()}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildHourlyForecast(ThemeData theme, bool isDark) {
    if (weatherData?.hourlyForecast == null || weatherData!.hourlyForecast!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 120,
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: weatherData!.hourlyForecast!.length > 12 ? 12 : weatherData!.hourlyForecast!.length,
        itemBuilder: (context, index) {
          final hour = weatherData!.hourlyForecast![index];
          final timeStr = index == 0 ? 'Now' : DateFormat('ha').format(hour.time);

          return Container(
            width: 70,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2B3C) : Colors.grey[100],
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? const Color(0xFF2A3B4C) : Colors.grey[300]!,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Icon(
                  hour.getIcon(),
                  size: 24,
                  color: Colors.blue,
                ),
                Text(
                  '${hour.temperature.toInt()}°',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDailyForecast(ThemeData theme, bool isDark) {
    if (weatherData?.dailyForecast == null || weatherData!.dailyForecast!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2B3C) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF2A3B4C) : Colors.grey[200]!,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '7-DAY FORECAST',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: 16),
          ...weatherData!.dailyForecast!.map((day) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 50,
                  child: Text(
                    day.getDayName(),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  day.getIcon(),
                  size: 24,
                  color: Colors.blue,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    day.getDescription(),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                Text(
                  '${day.tempMax.toInt()}° / ${day.tempMin.toInt()}°',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildWeatherDetails(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WEATHER DETAILS',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            childAspectRatio: 1.8,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _buildDetailCard(
                theme: theme,
                isDark: isDark,
                icon: Icons.thermostat,
                label: 'Feels like',
                value: '${weatherData!.feelsLike.toInt()}°',
              ),
              _buildDetailCard(
                theme: theme,
                isDark: isDark,
                icon: Icons.air,
                label: '${weatherData!.windDirection} wind',
                value: '${weatherData!.windSpeed.toInt()} km/h',
              ),
              _buildDetailCard(
                theme: theme,
                isDark: isDark,
                icon: Icons.water_drop,
                label: 'Humidity',
                value: '${weatherData!.humidity}%',
              ),
              _buildDetailCard(
                theme: theme,
                isDark: isDark,
                icon: Icons.wb_sunny_outlined,
                label: 'UV Index',
                value: weatherData!.getUvDisplay(),
              ),
              _buildDetailCard(
                theme: theme,
                isDark: isDark,
                icon: Icons.visibility,
                label: 'Visibility',
                value: '${weatherData!.visibility.toInt()} km',
              ),
              _buildDetailCard(
                theme: theme,
                isDark: isDark,
                icon: Icons.compress,
                label: 'Air pressure',
                value: '${weatherData!.airPressure} hPa',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard({
    required ThemeData theme,
    required bool isDark,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2B3C) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF2A3B4C) : Colors.grey[200]!,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black.withOpacity(0.3) : Colors.grey.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: theme.disabledColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: theme.textTheme.bodyLarge!.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}