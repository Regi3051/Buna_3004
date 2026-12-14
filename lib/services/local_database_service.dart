import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/coffee_model.dart';
import '../models/user_model.dart';

/// Layanan database SQLite lokal (`buna_database.db`) untuk menyimpan data
/// pengguna (tanpa password) dan daftar minuman Favorite yang terpisah per
/// Firebase UID.
class LocalDatabaseService {
  LocalDatabaseService({
    this.databaseFactoryOverride,
    this.databasePathOverride,
    this.databaseVersion = currentDbVersion,
  });

  static final LocalDatabaseService instance = LocalDatabaseService();

  static const String dbName = 'buna_database.db';
  static const int currentDbVersion = 2;

  static const String tableUsers = 'users';
  static const String tableFavorites = 'favorites';

  final DatabaseFactory? databaseFactoryOverride;
  final String? databasePathOverride;
  final int databaseVersion;

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final factory = databaseFactoryOverride ?? databaseFactory;
    final path = databasePathOverride ??
        p.join(await factory.getDatabasesPath(), dbName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        singleInstance: databasePathOverride == null,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createUsersTable(db);
    await _createFavoritesTable(db, tableName: tableFavorites);
  }

  /// Mendukung evolusi skema database SQLite antar-versi tanpa menghilangkan
  /// data pengguna atau daftar Favorite yang sudah tersimpan.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUsersTable(db);

      final existingTables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
        [tableFavorites],
      );

      if (existingTables.isEmpty) {
        await _createFavoritesTable(db, tableName: tableFavorites);
        return;
      }

      final columnsInfo = await db.rawQuery('PRAGMA table_info($tableFavorites)');
      final columnNames = columnsInfo
          .map((col) => (col['name'] ?? '').toString())
          .toSet();

      final hasAllV2Columns = const {
        'id',
        'user_uid',
        'beverage_unique_id',
        'title',
        'description',
        'image_url',
        'ingredients_json',
        'beverage_type',
        'temperature',
        'source_category',
        'created_at',
      }.every(columnNames.contains);

      if (!hasAllV2Columns) {
        const tempTable = '${tableFavorites}_v2';
        await _createFavoritesTable(db, tableName: tempTable);

        final oldRows = await db.query(tableFavorites);
        for (final row in oldRows) {
          final uid = (row['user_uid'] ?? '').toString();
          final uniqueId = (row['beverage_unique_id'] ?? '').toString();
          if (uid.isEmpty || uniqueId.isEmpty) continue;

          final rawTitle = (row['title'] ?? '').toString().trim();
          final rawCreatedAt = row['created_at'];
          final createdAt = _normalizeCreatedAt(rawCreatedAt);
          final defaultSource = uniqueId.startsWith('iced_')
              ? SourceCategory.icedEndpoint.name
              : SourceCategory.hotEndpoint.name;

          await db.insert(
            tempTable,
            {
              'user_uid': uid,
              'beverage_unique_id': uniqueId,
              'title': rawTitle.isNotEmpty ? rawTitle : uniqueId,
              'description': (row['description'] ?? '').toString(),
              'image_url': (row['image_url'] ?? '').toString(),
              'ingredients_json': (row['ingredients_json'] ?? '[]').toString(),
              'beverage_type':
                  (row['beverage_type'] ?? BeverageType.coffee.name).toString(),
              'temperature': (row['temperature'] ??
                      (uniqueId.startsWith('iced_')
                          ? BeverageTemperature.cold.name
                          : BeverageTemperature.hot.name))
                  .toString(),
              'source_category':
                  (row['source_category'] ?? defaultSource).toString(),
              'created_at': createdAt,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }

        await db.execute('DROP TABLE $tableFavorites');
        await db.execute('ALTER TABLE $tempTable RENAME TO $tableFavorites');
      }
    }
  }

  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
        uid TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createFavoritesTable(
    Database db, {
    required String tableName,
  }) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_uid TEXT NOT NULL,
        beverage_unique_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT,
        image_url TEXT,
        ingredients_json TEXT,
        beverage_type TEXT,
        temperature TEXT,
        source_category TEXT,
        created_at TEXT,
        UNIQUE (user_uid, beverage_unique_id)
      )
    ''');
  }

  /// Menyimpan atau memperbarui informasi dasar pengguna (tanpa password).
  Future<void> upsertUser(UserModel user) async {
    if (user.uid.isEmpty) return;
    final db = await database;
    await db.insert(
      tableUsers,
      user.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Membaca data pengguna berdasarkan Firebase UID menggunakan query berparameter.
  Future<UserModel?> getUserByUid(String uid) async {
    if (uid.isEmpty) return null;
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  /// Menambahkan satu item minuman ke tabel `favorites` milik [userUid].
  /// Duplikasi kombinasi (`user_uid`, `beverage_unique_id`) dicegah oleh constraint UNIQUE.
  Future<int> insertFavorite({
    required String userUid,
    required CoffeeModel beverage,
  }) async {
    if (userUid.isEmpty || beverage.uniqueId.isEmpty) return 0;
    final db = await database;
    return db.insert(
      tableFavorites,
      _beverageToFavoriteRow(userUid: userUid, beverage: beverage),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Memperbarui detail metadata minuman favorit yang sudah ada di SQLite
  /// (digunakan saat melengkapi hasil migrasi ID lama dengan data API).
  Future<int> updateFavoriteMetadata({
    required String userUid,
    required CoffeeModel beverage,
  }) async {
    if (userUid.isEmpty || beverage.uniqueId.isEmpty) return 0;
    final db = await database;
    return db.update(
      tableFavorites,
      {
        'title': beverage.title,
        'description': beverage.description,
        'image_url': beverage.image,
        'ingredients_json': jsonEncode(beverage.ingredients),
        'beverage_type': beverage.beverageType.name,
        'temperature': beverage.temperature.name,
        'source_category': beverage.sourceCategory.name,
      },
      where: 'user_uid = ? AND beverage_unique_id = ?',
      whereArgs: [userUid, beverage.uniqueId],
    );
  }

  /// Mengambil daftar lengkap minuman favorit milik [userUid] dari SQLite.
  Future<List<CoffeeModel>> getFavorites(String userUid) async {
    if (userUid.isEmpty) return const [];
    final db = await database;
    final rows = await db.query(
      tableFavorites,
      where: 'user_uid = ?',
      whereArgs: [userUid],
      orderBy: 'id ASC',
    );

    return rows
        .map(_favoriteRowToCoffeeModel)
        .where((item) => item.uniqueId.isNotEmpty)
        .toList();
  }

  /// Mengambil daftar `beverage_unique_id` favorit milik [userUid].
  Future<List<String>> getFavoriteIds(String userUid) async {
    if (userUid.isEmpty) return const [];
    final db = await database;
    final rows = await db.query(
      tableFavorites,
      columns: ['beverage_unique_id'],
      where: 'user_uid = ?',
      whereArgs: [userUid],
      orderBy: 'id ASC',
    );
    return rows
        .map((row) => (row['beverage_unique_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toList();
  }

  /// Menghapus satu minuman favorit milik [userUid] menggunakan query berparameter.
  Future<int> deleteFavorite({
    required String userUid,
    required String beverageUniqueId,
  }) async {
    if (userUid.isEmpty || beverageUniqueId.isEmpty) return 0;
    final db = await database;
    return db.delete(
      tableFavorites,
      where: 'user_uid = ? AND beverage_unique_id = ?',
      whereArgs: [userUid, beverageUniqueId],
    );
  }

  Map<String, Object?> _beverageToFavoriteRow({
    required String userUid,
    required CoffeeModel beverage,
  }) {
    return {
      'user_uid': userUid,
      'beverage_unique_id': beverage.uniqueId,
      'title': beverage.title,
      'description': beverage.description,
      'image_url': beverage.image,
      'ingredients_json': jsonEncode(beverage.ingredients),
      'beverage_type': beverage.beverageType.name,
      'temperature': beverage.temperature.name,
      'source_category': beverage.sourceCategory.name,
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  CoffeeModel _favoriteRowToCoffeeModel(Map<String, Object?> row) {
    final uniqueId = (row['beverage_unique_id'] ?? '').toString().trim();
    final id = _extractNumericId(uniqueId);
    final sourceCategory = _parseSourceCategory(
      (row['source_category'] ?? '').toString(),
      uniqueId: uniqueId,
    );
    final beverageType = _parseBeverageType(
      (row['beverage_type'] ?? '').toString(),
    );
    final temperature = _parseTemperature(
      (row['temperature'] ?? '').toString(),
      fallbackCategory: sourceCategory,
    );

    return CoffeeModel(
      id: id,
      uniqueId: uniqueId,
      title: (row['title'] ?? uniqueId).toString(),
      description: (row['description'] ?? '').toString(),
      ingredients: _decodeIngredientsJson(row['ingredients_json']),
      image: (row['image_url'] ?? '').toString(),
      sourceCategory: sourceCategory,
      beverageType: beverageType,
      temperature: temperature,
    );
  }

  static int _extractNumericId(String uniqueId) {
    final parts = uniqueId.split('_');
    if (parts.length < 2) return 0;
    return int.tryParse(parts.last) ?? 0;
  }

  static SourceCategory _parseSourceCategory(
    String value, {
    required String uniqueId,
  }) {
    if (value == SourceCategory.icedEndpoint.name) {
      return SourceCategory.icedEndpoint;
    }
    if (value == SourceCategory.hotEndpoint.name) {
      return SourceCategory.hotEndpoint;
    }
    return uniqueId.startsWith('iced_')
        ? SourceCategory.icedEndpoint
        : SourceCategory.hotEndpoint;
  }

  static BeverageType _parseBeverageType(String value) {
    return value == BeverageType.nonCoffee.name
        ? BeverageType.nonCoffee
        : BeverageType.coffee;
  }

  static BeverageTemperature _parseTemperature(
    String value, {
    required SourceCategory fallbackCategory,
  }) {
    if (value == BeverageTemperature.hot.name) {
      return BeverageTemperature.hot;
    }
    if (value == BeverageTemperature.cold.name) {
      return BeverageTemperature.cold;
    }
    return fallbackCategory == SourceCategory.icedEndpoint
        ? BeverageTemperature.cold
        : BeverageTemperature.hot;
  }

  static List<String> _decodeIngredientsJson(Object? raw) {
    if (raw == null) return const [];
    final text = raw.toString().trim();
    if (text.isEmpty) return const [];
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        return decoded
            .map((item) => item?.toString().trim() ?? '')
            .where((item) => item.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Abaikan JSON tidak valid agar daftar favorit tetap dapat dimuat.
    }
    return const [];
  }

  static String _normalizeCreatedAt(Object? rawCreatedAt) {
    if (rawCreatedAt is int) {
      return DateTime.fromMillisecondsSinceEpoch(rawCreatedAt)
          .toIso8601String();
    }
    if (rawCreatedAt is String && rawCreatedAt.trim().isNotEmpty) {
      final asInt = int.tryParse(rawCreatedAt.trim());
      if (asInt != null) {
        return DateTime.fromMillisecondsSinceEpoch(asInt).toIso8601String();
      }
      return rawCreatedAt.trim();
    }
    return DateTime.now().toIso8601String();
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
