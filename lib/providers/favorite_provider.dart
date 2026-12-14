import 'package:flutter/foundation.dart';

import '../models/coffee_model.dart';
import '../services/database_helper.dart';

/// Provider untuk mengelola daftar minuman favorit berbasis SQLite
/// yang dipisahkan per Firebase UID.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  final List<String> _favoriteIds = [];
  String? _currentUid;
  bool _isLoaded = false;
  bool _isSyncing = false;

  List<String> get favoriteIds => List.unmodifiable(_favoriteIds);
  String? get currentUid => _currentUid;
  bool get isLoaded => _isLoaded;

  bool isFavorite(String uniqueId) => _favoriteIds.contains(uniqueId);

  /// Menyelaraskan daftar favorit dengan Firebase UID pengguna aktif.
  /// Saat logout (`uid == null`), daftar di memori dikosongkan tanpa menghapus
  /// data pada database SQLite.
  Future<void> syncUser(String? uid) async {
    if (_currentUid == uid && (_isLoaded || _isSyncing)) {
      return;
    }

    _currentUid = uid;
    _isLoaded = false;
    _isSyncing = true;
    _favoriteIds.clear();

    // Tunda satu microtask agar aman dipanggil dari ChangeNotifierProxyProvider.update.
    await Future<void>.value();
    if (_currentUid != uid) {
      return;
    }

    if (uid == null || uid.isEmpty) {
      _isSyncing = false;
      _isLoaded = true;
      notifyListeners();
      return;
    }

    try {
      final savedIds = await _databaseHelper.getFavoriteIds(uid);
      if (_currentUid == uid) {
        _favoriteIds
          ..clear()
          ..addAll(savedIds);
      }
    } catch (_) {
      // Abaikan kesalahan pembacaan agar UI tetap responsif.
    }

    if (_currentUid == uid) {
      _isSyncing = false;
      _isLoaded = true;
      notifyListeners();
    }
  }

  /// Menambahkan atau menghapus minuman favorit milik pengguna aktif.
  Future<void> toggleFavorite(String uniqueId) async {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty) return;

    if (_favoriteIds.contains(uniqueId)) {
      _favoriteIds.remove(uniqueId);
      notifyListeners();
      await _databaseHelper.deleteFavorite(
        userUid: uid,
        beverageUniqueId: uniqueId,
      );
    } else {
      _favoriteIds.add(uniqueId);
      notifyListeners();
      await _databaseHelper.insertFavorite(
        userUid: uid,
        beverageUniqueId: uniqueId,
      );
    }
  }

  /// Menghapus minuman tertentu dari daftar favorit pengguna aktif.
  Future<void> removeFavorite(String uniqueId) async {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty) return;
    if (!_favoriteIds.remove(uniqueId)) {
      return;
    }
    notifyListeners();
    await _databaseHelper.deleteFavorite(
      userUid: uid,
      beverageUniqueId: uniqueId,
    );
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
}
