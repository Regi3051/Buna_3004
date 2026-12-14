import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider untuk menyimpan dan mengubah preferensi Light/Dark Mode
/// menggunakan SharedPreferences.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String storageKey = 'buna_theme_mode';

  final Future<SharedPreferences> Function() _prefsProvider;

  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Memuat preferensi tema yang tersimpan di SharedPreferences.
  Future<void> loadTheme() async {
    try {
      final prefs = await _prefsProvider();
      final saved = prefs.getString(storageKey);
      _themeMode = saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      _themeMode = ThemeMode.light;
    }
    notifyListeners();
  }

  /// Mengganti mode tema (Light / Dark) dan menyimpannya ke SharedPreferences.
  Future<void> toggleDarkMode(bool enabled) async {
    final nextMode = enabled ? ThemeMode.dark : ThemeMode.light;
    if (_themeMode == nextMode) return;

    _themeMode = nextMode;
    notifyListeners();

    final prefs = await _prefsProvider();
    await prefs.setString(storageKey, enabled ? 'dark' : 'light');
  }
}
