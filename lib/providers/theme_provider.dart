import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider untuk preferensi Light/Dark Mode di SharedPreferences (`is_dark_mode`).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({Future<SharedPreferences> Function()? prefsProvider})
      : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'is_dark_mode';
  static const String _legacyStorageKey = 'buna_theme_mode';

  final Future<SharedPreferences> Function() _prefsProvider;
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> loadTheme() async {
    try {
      final prefs = await _prefsProvider();
      final isDark = prefs.getBool(storageKey) ??
          (prefs.getString(_legacyStorageKey) == 'dark');
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool enabled) async {
    final nextMode = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;
    _themeMode = nextMode;
    notifyListeners();

    final prefs = await _prefsProvider();
    await prefs.setBool(storageKey, enabled);
  }
}
