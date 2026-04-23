import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  CollectionReference get searchHistoryCollection =>
      firestore.collection('search_history');

  CollectionReference get userPreferencesCollection =>
      firestore.collection('user_preferences');

  // Save search to Firestore
  Future<void> saveSearch(String query) async {
    try {
      if (query.isEmpty) return;

      await searchHistoryCollection.add({
        'query': query,
        'timestamp': FieldValue.serverTimestamp(),
        'created_at': DateTime.now().toIso8601String(),
      });
      print('✅ Search saved to Firestore: $query');
    } catch (e) {
      print('❌ Error saving search to Firestore: $e');
      rethrow;
    }
  }

  // Get recent searches from Firestore
  Future<List<String>> getRecentSearches({int limit = 10}) async {
    try {
      final snapshot = await searchHistoryCollection
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return data['query'] as String? ?? '';
      })
          .where((query) => query.isNotEmpty)
          .toList();
    } catch (e) {
      print('❌ Error getting searches from Firestore: $e');
      return [];
    }
  }

  // Save favorites to Firestore
  Future<void> saveFavorites(List<String> favorites) async {
    try {
      await userPreferencesCollection.doc('favorites').set({
        'cities': favorites,
        'updated_at': FieldValue.serverTimestamp(),
      });
      print('✅ Favorites saved to Firestore: $favorites');
    } catch (e) {
      print('❌ Error saving favorites to Firestore: $e');
      rethrow;
    }
  }

  // Get favorites from Firestore
  Future<List<String>> getFavorites() async {
    try {
      final doc = await userPreferencesCollection.doc('favorites').get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final cities = data['cities'] as List<dynamic>? ?? [];
        return cities.map((city) => city.toString()).toList();
      }
      return [];
    } catch (e) {
      print('❌ Error getting favorites from Firestore: $e');
      return [];
    }
  }

  // Test Firebase connection
  Future<void> testConnection() async {
    try {
      await firestore.collection('test').doc('connection').set({
        'test': 'Firebase is working!',
        'timestamp': FieldValue.serverTimestamp(),
      });
      print('✅ Firebase connection test PASSED');
    } catch (e) {
      print('❌ Firebase connection test FAILED: $e');
    }
  }
}