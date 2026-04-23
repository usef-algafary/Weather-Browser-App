import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en', '');

  Locale get locale => _locale;

  LocaleProvider() {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? languageCode = prefs.getString('languageCode');
      
      if (languageCode != null) {
        _locale = Locale(languageCode, '');
      } else {
        _locale = const Locale('en', '');
      }
      
      notifyListeners();
    } catch (e) {
      print('Error loading locale: $e');
      _locale = const Locale('en', '');
      notifyListeners();
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;

    _locale = locale;
    notifyListeners();

    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('languageCode', locale.languageCode);
    } catch (e) {
      print('Error saving locale: $e');
    }
  }

  Future<void> toggleLocale() async {
    if (_locale.languageCode == 'en') {
      await setLocale(const Locale('ar', ''));
    } else {
      await setLocale(const Locale('en', ''));
    }
  }
}