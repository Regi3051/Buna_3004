import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider untuk menyimpan dan mengubah preferensi Light/Dark Mode
/// menggunakan SharedPreferences (`is_dark_mode`).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'is_dark_mode';
  static const String _legacyStorageKey = 'buna_theme_mode';

  final Future<SharedPreferences> Function() _prefsProvider;

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Memuat preferensi tema yang tersimpan di SharedPreferences (`is_dark_mode`).
  Future<void> loadTheme() async {
    try {
      final prefs = await _prefsProvider();
      final savedBool = prefs.getBool(storageKey);
      if (savedBool != null) {
        _themeMode = savedBool ? ThemeMode.dark : ThemeMode.light;
      } else {
        final legacy = prefs.getString(_legacyStorageKey);
        _themeMode = legacy == 'dark' ? ThemeMode.dark : ThemeMode.light;
      }
    } catch (_) {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  /// Mengganti mode tema (Light / Dark) dan menyimpannya ke SharedPreferences
  /// pada key `is_dark_mode`.
  Future<void> toggleDarkMode(bool enabled) async {
    final nextMode = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;

    _themeMode = nextMode;
    notifyListeners();

    final prefs = await _prefsProvider();
    await prefs.setBool(storageKey, enabled);
  }
}
