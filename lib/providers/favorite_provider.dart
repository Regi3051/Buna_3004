import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/coffee_model.dart';
import '../services/local_database_service.dart';

/// Provider untuk mengelola daftar minuman favorit berbasis SQLite
/// yang dipisahkan per Firebase UID serta migrasi satu kali dari
/// SharedPreferences format lama.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({
    LocalDatabaseService? databaseService,
    LocalDatabaseService? databaseHelper,
    Future<SharedPreferences> Function()? prefsProvider,
  })  : _databaseService =
            databaseService ?? databaseHelper ?? LocalDatabaseService.instance,
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  /// Key SharedPreferences lama yang mungkin menyimpan daftar ID favorit.
  static const List<String> legacyFavoriteKeys = [
    'buna_favorites',
    'favorite_ids',
    'buna_favorite_ids',
    'favorites',
  ];

  static const String legacyMigrationDoneKey = 'buna_favorites_migrated_v2';

  final LocalDatabaseService _databaseService;
  final Future<SharedPreferences> Function() _prefsProvider;

  final List<CoffeeModel> _favorites = [];
  List<CoffeeModel> _catalogCache = const [];
  String? _currentUid;
  bool _isLoaded = false;
  bool _isSyncing = false;
  bool _hasPendingLegacyMigration = false;
  String? _migrationNotice;

  /// Daftar lengkap minuman favorit milik pengguna aktif dari SQLite.
  List<CoffeeModel> get favorites => List.unmodifiable(_favorites);

  /// Daftar `uniqueId` favorit milik pengguna aktif.
  List<String> get favoriteIds =>
      List.unmodifiable(_favorites.map((item) => item.uniqueId));

  String? get currentUid => _currentUid;
  bool get isLoaded => _isLoaded;
  bool get hasPendingLegacyMigration => _hasPendingLegacyMigration;
  String? get migrationNotice => _migrationNotice;

  bool isFavorite(String uniqueId) =>
      _favorites.any((item) => item.uniqueId == uniqueId);

  /// Memperbarui cache katalog API untuk melengkapi data favorit hasil migrasi
  /// atau item yang ditambahkan hanya lewat ID.
  Future<void> updateCatalog(List<CoffeeModel> catalogBeverages) async {
    _catalogCache = List<CoffeeModel>.from(catalogBeverages);
    final uid = _currentUid;
    if (uid == null || uid.isEmpty || _catalogCache.isEmpty) {
      return;
    }

    await Future<void>.value();
    if (_currentUid != uid) return;

    var changed = false;
    if (_hasPendingLegacyMigration) {
      changed = await _migrateLegacyFavoritesIfNeeded(uid);
    }

    if (await _enrichStoredFavoritesFromCatalog(uid)) {
      changed = true;
    }

    if (changed && _currentUid == uid) {
      final refreshed = await _databaseService.getFavorites(uid);
      if (_currentUid == uid) {
        _favorites
          ..clear()
          ..addAll(refreshed);
        notifyListeners();
      }
    }
  }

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
    _hasPendingLegacyMigration = false;
    _migrationNotice = null;
    _favorites.clear();

    // Tunda satu microtask agar aman dipanggil dari ChangeNotifierProxyProvider.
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
      try {
        await _migrateLegacyFavoritesIfNeeded(uid);
      } catch (_) {
        // Jangan biarkan kegagalan SharedPreferences menghalangi pembacaan SQLite.
      }
      await _enrichStoredFavoritesFromCatalog(uid);
      final savedFavorites = await _databaseService.getFavorites(uid);
      if (_currentUid == uid) {
        _favorites
          ..clear()
          ..addAll(savedFavorites);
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

  /// Menambahkan atau menghapus minuman favorit milik pengguna aktif di SQLite.
  Future<void> toggleFavorite(
    String uniqueId, {
    CoffeeModel? beverage,
  }) async {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty || uniqueId.isEmpty) return;

    final existingIndex =
        _favorites.indexWhere((item) => item.uniqueId == uniqueId);
    if (existingIndex != -1) {
      _favorites.removeAt(existingIndex);
      notifyListeners();
      await _databaseService.deleteFavorite(
        userUid: uid,
        beverageUniqueId: uniqueId,
      );
      return;
    }

    final resolved = beverage ??
        _findInCatalog(uniqueId) ??
        CoffeeModel.fallbackFromUniqueId(uniqueId);
    _favorites.add(resolved);
    notifyListeners();
    await _databaseService.insertFavorite(
      userUid: uid,
      beverage: resolved,
    );
  }

  /// Helper ergonomis untuk toggle favorit langsung dengan objek [CoffeeModel].
  Future<void> toggleBeverageFavorite(CoffeeModel beverage) =>
      toggleFavorite(beverage.uniqueId, beverage: beverage);

  /// Menghapus minuman tertentu dari daftar favorit pengguna aktif di SQLite.
  Future<void> removeFavorite(String uniqueId) async {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty) return;

    final previousLength = _favorites.length;
    _favorites.removeWhere((item) => item.uniqueId == uniqueId);
    if (_favorites.length == previousLength) {
      return;
    }

    notifyListeners();
    await _databaseService.deleteFavorite(
      userUid: uid,
      beverageUniqueId: uniqueId,
    );
  }

  /// Mengembalikan daftar [CoffeeModel] yang termasuk dalam favorit.
  List<CoffeeModel> filterFavorites(List<CoffeeModel> allBeverages) {
    final byId = {
      for (final beverage in allBeverages) beverage.uniqueId: beverage,
    };

    final matched = <CoffeeModel>[];
    for (final stored in _favorites) {
      matched.add(byId[stored.uniqueId] ?? stored);
    }
    return matched;
  }

  CoffeeModel? _findInCatalog(String uniqueId) {
    for (final item in _catalogCache) {
      if (item.uniqueId == uniqueId) {
        return item;
      }
    }
    return null;
  }

  /// Melakukan migrasi satu kali dari SharedPreferences format lama (daftar ID)
  /// ke tabel SQLite `favorites`. Data lama tidak dihapus sebelum seluruh item
  /// terlengkapi dari API dan terverifikasi tersimpan di SQLite.
  Future<bool> _migrateLegacyFavoritesIfNeeded(String uid) async {
    final prefs = await _prefsProvider();
    final alreadyDone = prefs.getBool(legacyMigrationDoneKey) ?? false;
    final legacyIds = _readLegacyIdsFromPrefs(prefs);

    if (legacyIds.isEmpty) {
      _hasPendingLegacyMigration = false;
      _migrationNotice = null;
      return false;
    }

    if (alreadyDone) {
      _hasPendingLegacyMigration = false;
      _migrationNotice = null;
      return false;
    }

    final catalogById = {
      for (final item in _catalogCache) item.uniqueId: item,
    };

    var allEnrichedFromApi = catalogById.isNotEmpty;
    for (final id in legacyIds) {
      final apiMatch = catalogById[id];
      final target = apiMatch ?? CoffeeModel.fallbackFromUniqueId(id);
      if (apiMatch == null) {
        allEnrichedFromApi = false;
      }

      await _databaseService.insertFavorite(
        userUid: uid,
        beverage: target,
      );
      if (apiMatch != null) {
        await _databaseService.updateFavoriteMetadata(
          userUid: uid,
          beverage: apiMatch,
        );
      }
    }

    // Verifikasi bahwa seluruh ID migrasi benar-benar tersimpan di SQLite.
    final storedIds = (await _databaseService.getFavoriteIds(uid)).toSet();
    final allSavedInSqlite = legacyIds.every(storedIds.contains);

    if (!allSavedInSqlite) {
      _hasPendingLegacyMigration = true;
      _migrationNotice =
          'Migrasi data favorit lama belum dapat diverifikasi di SQLite; '
          'data lama tetap dipertahankan.';
      return true;
    }

    if (!allEnrichedFromApi) {
      _hasPendingLegacyMigration = true;
      _migrationNotice =
          'Sebagian favorit hasil migrasi lama belum memiliki detail lengkap '
          'karena data API belum tersedia. Data lama tetap dipertahankan hingga '
          'informasi minuman lengkap.';
      return true;
    }

    // Hapus data SharedPreferences lama hanya setelah migrasi lengkap & terverifikasi.
    for (final key in legacyFavoriteKeys) {
      if (prefs.containsKey(key)) {
        await prefs.remove(key);
      }
    }
    await prefs.setBool(legacyMigrationDoneKey, true);
    _hasPendingLegacyMigration = false;
    _migrationNotice = null;
    return true;
  }

  Future<bool> _enrichStoredFavoritesFromCatalog(String uid) async {
    if (_catalogCache.isEmpty) return false;
    final catalogById = {
      for (final item in _catalogCache) item.uniqueId: item,
    };

    final stored = await _databaseService.getFavorites(uid);
    var updatedAny = false;
    for (final item in stored) {
      final isIncomplete = item.title == item.uniqueId &&
          item.description.isEmpty &&
          item.image.isEmpty;
      final apiMatch = catalogById[item.uniqueId];
      if (isIncomplete && apiMatch != null) {
        await _databaseService.updateFavoriteMetadata(
          userUid: uid,
          beverage: apiMatch,
        );
        updatedAny = true;
      }
    }
    return updatedAny;
  }

  List<String> _readLegacyIdsFromPrefs(SharedPreferences prefs) {
    final ids = <String>[];
    final seen = <String>{};

    for (final key in legacyFavoriteKeys) {
      final stringList = prefs.getStringList(key);
      if (stringList != null) {
        for (final item in stringList) {
          final normalized = item.trim();
          if (normalized.isNotEmpty && seen.add(normalized)) {
            ids.add(normalized);
          }
        }
        continue;
      }

      final rawString = prefs.getString(key);
      if (rawString != null && rawString.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(rawString);
          if (decoded is List) {
            for (final item in decoded) {
              final normalized = item?.toString().trim() ?? '';
              if (normalized.isNotEmpty && seen.add(normalized)) {
                ids.add(normalized);
              }
            }
          }
        } catch (_) {
          // Abaikan nilai non-JSON pada key lama.
        }
      }
    }

    return ids;
  }
}
