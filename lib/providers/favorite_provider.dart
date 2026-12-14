import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/coffee_model.dart';
import '../services/local_database_service.dart';

/// Provider daftar favorit berbasis SQLite per Firebase UID beserta migrasi
/// satu kali dari SharedPreferences format lama.
class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({
    LocalDatabaseService? databaseService,
    LocalDatabaseService? databaseHelper,
    Future<SharedPreferences> Function()? prefsProvider,
  })  : _db = databaseService ?? databaseHelper ?? LocalDatabaseService.instance,
        _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const legacyFavoriteKeys = [
    'buna_favorites',
    'favorite_ids',
    'buna_favorite_ids',
    'favorites',
  ];
  static const legacyMigrationDoneKey = 'buna_favorites_migrated_v2';

  final LocalDatabaseService _db;
  final Future<SharedPreferences> Function() _prefsProvider;

  final List<CoffeeModel> _favorites = [];
  List<CoffeeModel> _catalogCache = const [];
  String? _currentUid;
  bool _isLoaded = false;
  bool _isSyncing = false;
  bool _hasPendingLegacyMigration = false;
  String? _migrationNotice;

  List<CoffeeModel> get favorites => List.unmodifiable(_favorites);
  List<String> get favoriteIds =>
      List.unmodifiable(_favorites.map((item) => item.uniqueId));
  String? get currentUid => _currentUid;
  bool get isLoaded => _isLoaded;
  bool get hasPendingLegacyMigration => _hasPendingLegacyMigration;
  String? get migrationNotice => _migrationNotice;

  bool isFavorite(String uniqueId) =>
      _favorites.any((item) => item.uniqueId == uniqueId);

  Future<void> updateCatalog(List<CoffeeModel> catalogBeverages) async {
    _catalogCache = List<CoffeeModel>.from(catalogBeverages);
    final uid = _currentUid;
    if (uid == null || uid.isEmpty || _catalogCache.isEmpty) return;

    await Future<void>.value();
    if (_currentUid != uid) return;

    var changed = _hasPendingLegacyMigration &&
        await _migrateLegacyFavoritesIfNeeded(uid);
    if (await _enrichStoredFavoritesFromCatalog(uid)) changed = true;

    if (changed && _currentUid == uid) {
      await _reloadFavorites(uid);
      notifyListeners();
    }
  }

  /// Menyelaraskan favorit dengan UID aktif; saat logout (`uid == null`) hanya
  /// membersihkan state memori tanpa menghapus data SQLite.
  Future<void> syncUser(String? uid) async {
    if (_currentUid == uid && (_isLoaded || _isSyncing)) return;

    _currentUid = uid;
    _isLoaded = false;
    _isSyncing = true;
    _hasPendingLegacyMigration = false;
    _migrationNotice = null;
    _favorites.clear();

    // Tunda satu microtask agar aman dipanggil dari ChangeNotifierProxyProvider.
    await Future<void>.value();
    if (_currentUid != uid) return;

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
      await _reloadFavorites(uid);
    } catch (_) {}

    if (_currentUid == uid) {
      _isSyncing = false;
      _isLoaded = true;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite(String uniqueId, {CoffeeModel? beverage}) async {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty || uniqueId.isEmpty) return;

    final idx = _favorites.indexWhere((item) => item.uniqueId == uniqueId);
    if (idx != -1) {
      _favorites.removeAt(idx);
      notifyListeners();
      await _db.deleteFavorite(userUid: uid, beverageUniqueId: uniqueId);
      return;
    }

    final resolved = beverage ??
        _catalogCache.where((b) => b.uniqueId == uniqueId).firstOrNull ??
        CoffeeModel.fallbackFromUniqueId(uniqueId);
    _favorites.add(resolved);
    notifyListeners();
    await _db.insertFavorite(userUid: uid, beverage: resolved);
  }

  Future<void> toggleBeverageFavorite(CoffeeModel beverage) =>
      toggleFavorite(beverage.uniqueId, beverage: beverage);

  Future<void> removeFavorite(String uniqueId) async {
    final uid = _currentUid;
    if (uid == null || uid.isEmpty) return;
    final prevLength = _favorites.length;
    _favorites.removeWhere((item) => item.uniqueId == uniqueId);
    if (_favorites.length == prevLength) return;

    notifyListeners();
    await _db.deleteFavorite(userUid: uid, beverageUniqueId: uniqueId);
  }

  List<CoffeeModel> filterFavorites(List<CoffeeModel> allBeverages) {
    final byId = {for (final b in allBeverages) b.uniqueId: b};
    return [for (final stored in _favorites) byId[stored.uniqueId] ?? stored];
  }

  Future<void> _reloadFavorites(String uid) async {
    final saved = await _db.getFavorites(uid);
    if (_currentUid != uid) return;
    _favorites
      ..clear()
      ..addAll(saved);
  }

  Future<bool> _migrateLegacyFavoritesIfNeeded(String uid) async {
    final prefs = await _prefsProvider();
    final legacyIds = _readLegacyIdsFromPrefs(prefs);
    if (legacyIds.isEmpty || (prefs.getBool(legacyMigrationDoneKey) ?? false)) {
      _hasPendingLegacyMigration = false;
      _migrationNotice = null;
      return false;
    }

    final catalogById = {for (final b in _catalogCache) b.uniqueId: b};
    var allEnrichedFromApi = catalogById.isNotEmpty;

    for (final id in legacyIds) {
      final apiMatch = catalogById[id];
      if (apiMatch == null) allEnrichedFromApi = false;
      await _db.insertFavorite(
        userUid: uid,
        beverage: apiMatch ?? CoffeeModel.fallbackFromUniqueId(id),
      );
      if (apiMatch != null) {
        await _db.updateFavoriteMetadata(userUid: uid, beverage: apiMatch);
      }
    }

    final storedIds = (await _db.getFavoriteIds(uid)).toSet();
    if (!legacyIds.every(storedIds.contains)) {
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

    for (final key in legacyFavoriteKeys) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    }
    await prefs.setBool(legacyMigrationDoneKey, true);
    _hasPendingLegacyMigration = false;
    _migrationNotice = null;
    return true;
  }

  Future<bool> _enrichStoredFavoritesFromCatalog(String uid) async {
    if (_catalogCache.isEmpty) return false;
    final catalogById = {for (final b in _catalogCache) b.uniqueId: b};
    var updated = false;
    for (final item in await _db.getFavorites(uid)) {
      final isIncomplete = item.title == item.uniqueId &&
          item.description.isEmpty &&
          item.image.isEmpty;
      final apiMatch = catalogById[item.uniqueId];
      if (isIncomplete && apiMatch != null) {
        await _db.updateFavoriteMetadata(userUid: uid, beverage: apiMatch);
        updated = true;
      }
    }
    return updated;
  }

  List<String> _readLegacyIdsFromPrefs(SharedPreferences prefs) {
    final ids = <String>{};
    for (final key in legacyFavoriteKeys) {
      final list = prefs.getStringList(key);
      if (list != null) {
        ids.addAll(list.map((e) => e.trim()).where((e) => e.isNotEmpty));
        continue;
      }
      final raw = prefs.getString(key)?.trim() ?? '';
      if (raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          ids.addAll(
            decoded.map((e) => e?.toString().trim() ?? '').where((e) => e.isNotEmpty),
          );
        }
      } catch (_) {}
    }
    return ids.toList();
  }
}
