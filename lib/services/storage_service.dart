import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String favoritesKey = 'favorites';

  Future<List<String>> loadFavorites() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(favoritesKey) ?? [];
    } catch (e) {
      print('Error loading favorites: $e');
      return [];
    }
  }

  Future<bool> saveFavorites(List<String> favorites) async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      return await prefs.setStringList(favoritesKey, favorites);
    } catch (e) {
      print('Error saving favorites: $e');
      return false;
    }
  }

  Future<bool> addFavorite(String city) async {
    List<String> favorites = await loadFavorites();
    if (!favorites.contains(city)) {
      favorites.add(city);
      return await saveFavorites(favorites);
    }
    return false;
  }

  Future<bool> removeFavorite(String city) async {
    List<String> favorites = await loadFavorites();
    if (favorites.contains(city)) {
      favorites.remove(city);
      return await saveFavorites(favorites);
    }
    return false;
  }
}