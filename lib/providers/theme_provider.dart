import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  static const _key = 'theme_mode';

  ThemeProvider(this._prefs);

  ThemeMode get themeMode {
    final val = _prefs.getString(_key) ?? 'light';
    switch (val) {
      case 'dark': return ThemeMode.dark;
      default: return ThemeMode.light;
    }
  }

  bool get isDark => themeMode == ThemeMode.dark;

  void toggleTheme() => setTheme(isDark ? ThemeMode.light : ThemeMode.dark);

  Future<void> setTheme(ThemeMode mode) async {
    switch (mode) {
      case ThemeMode.dark:  await _prefs.setString(_key, 'dark'); break;
      default:              await _prefs.setString(_key, 'light');
    }
    notifyListeners();
  }
}
