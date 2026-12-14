import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/coffee_model.dart';

/// Provider untuk mengelola daftar minuman favorit menggunakan SharedPreferences.
///
/// Menyimpan `uniqueId` (`hot_<id>` / `iced_<id>`) agar tidak terjadi
/// bentrokan ID antar endpoint dan tetap tersimpan saat aplikasi dibuka ulang
/// maupun setelah pengguna logout.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String _storageKey = 'buna_favorite_unique_ids';

  final Future<SharedPreferences> Function() _prefsProvider;

  final List<String> _favoriteIds = [];
  bool _isLoaded = false;

  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);
  bool get isLoaded => _isLoaded;

  bool isFavorite(String uniqueId) => _favoriteIds.contains(uniqueId);

  /// Memuat daftar `uniqueId` favorit yang tersimpan secara lokal.
  Future<void> loadFavorites() async {
    try {
      final prefs = await _prefsProvider();
      final savedIds = prefs.getStringList(_storageKey) ?? const [];
      _favoriteIds
        ..clear()
        ..addAll(savedIds.where((id) => id.trim().isNotEmpty));
    } catch (_) {
      // Abaikan kesalahan pembacaan agar aplikasi tetap berjalan normal.
    }

    _isLoaded = true;
    notifyListeners();
  }

  /// Menambahkan atau menghapus minuman dari daftar favorit.
  Future<void> toggleFavorite(String uniqueId) async {
    if (_favoriteIds.contains(uniqueId)) {
      _favoriteIds.remove(uniqueId);
    } else {
      _favoriteIds.add(uniqueId);
    }
    notifyListeners();
    await _saveFavorites();
  }

  /// Menghapus minuman tertentu dari daftar favorit.
  Future<void> removeFavorite(String uniqueId) async {
    if (!_favoriteIds.remove(uniqueId)) {
      return;
    }
    notifyListeners();
    await _saveFavorites();
  }

  /// Mengembalikan daftar [CoffeeModel] yang termasuk dalam favorit.
  List<CoffeeModel> filterFavorites(List<CoffeeModel> allBeverages) {
    final byId = {
      for (final beverage in allBeverages) beverage.uniqueId: beverage,
    };

    final favorites = <CoffeeModel>[];
    for (final id in _favoriteIds) {
      final match = byId[id];
      if (match != null) {
        favorites.add(match);
      }
    }
    return favorites;
  }

  Future<void> _saveFavorites() async {
    final prefs = await _prefsProvider();
    await prefs.setStringList(_storageKey, List<String>.from(_favoriteIds));
  }
}
