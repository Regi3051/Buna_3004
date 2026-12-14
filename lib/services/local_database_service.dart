import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/coffee_model.dart';
import '../models/user_model.dart';

/// Layanan database SQLite lokal (`buna_database.db`) untuk menyimpan data
/// pengguna (tanpa password) dan daftar Favorite per Firebase UID.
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

  static const _v2FavoriteColumns = {
    'id', 'user_uid', 'beverage_unique_id', 'title', 'description',
    'image_url', 'ingredients_json', 'beverage_type', 'temperature',
    'source_category', 'created_at',
  };

  final DatabaseFactory? databaseFactoryOverride;
  final String? databasePathOverride;
  final int databaseVersion;

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    final factory = databaseFactoryOverride ?? databaseFactory;
    final path = databasePathOverride ??
        p.join(await factory.getDatabasesPath(), dbName);

    _database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        singleInstance: databasePathOverride == null,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createUsersTable(db);
    await _createFavoritesTable(db, tableFavorites);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion >= 2) return;
    await _createUsersTable(db);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      [tableFavorites],
    );
    if (tables.isEmpty) {
      await _createFavoritesTable(db, tableFavorites);
      return;
    }

    final cols = await db.rawQuery('PRAGMA table_info($tableFavorites)');
    final colNames = cols.map((c) => (c['name'] ?? '').toString()).toSet();
    if (_v2FavoriteColumns.every(colNames.contains)) return;

    const tempTable = '${tableFavorites}_v2';
    await _createFavoritesTable(db, tempTable);

    for (final row in await db.query(tableFavorites)) {
      final uid = (row['user_uid'] ?? '').toString();
      final uniqueId = (row['beverage_unique_id'] ?? '').toString();
      if (uid.isEmpty || uniqueId.isEmpty) continue;

      final isIced = uniqueId.startsWith('iced_');
      final title = (row['title'] ?? '').toString().trim();
      await db.insert(
        tempTable,
        {
          'user_uid': uid,
          'beverage_unique_id': uniqueId,
          'title': title.isNotEmpty ? title : uniqueId,
          'description': (row['description'] ?? '').toString(),
          'image_url': (row['image_url'] ?? '').toString(),
          'ingredients_json': (row['ingredients_json'] ?? '[]').toString(),
          'beverage_type':
              (row['beverage_type'] ?? BeverageType.coffee.name).toString(),
          'temperature': (row['temperature'] ??
                  (isIced
                      ? BeverageTemperature.cold.name
                      : BeverageTemperature.hot.name))
              .toString(),
          'source_category': (row['source_category'] ??
                  (isIced
                      ? SourceCategory.icedEndpoint.name
                      : SourceCategory.hotEndpoint.name))
              .toString(),
          'created_at': _normalizeCreatedAt(row['created_at']),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await db.execute('DROP TABLE $tableFavorites');
    await db.execute('ALTER TABLE $tempTable RENAME TO $tableFavorites');
  }

  Future<void> _createUsersTable(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS $tableUsers (
      uid TEXT PRIMARY KEY,
      full_name TEXT NOT NULL,
      email TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''');

  Future<void> _createFavoritesTable(Database db, String name) => db.execute('''
    CREATE TABLE IF NOT EXISTS $name (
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

  Future<void> upsertUser(UserModel user) async {
    if (user.uid.isEmpty) return;
    final db = await database;
    await db.insert(
      tableUsers,
      user.toSqliteMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserModel?> getUserByUid(String uid) async {
    if (uid.isEmpty) return null;
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    return rows.isEmpty ? null : UserModel.fromMap(rows.first);
  }

  Future<int> insertFavorite({
    required String userUid,
    required CoffeeModel beverage,
  }) async {
    if (userUid.isEmpty || beverage.uniqueId.isEmpty) return 0;
    final db = await database;
    return db.insert(
      tableFavorites,
      {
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
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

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
        .map(_rowToCoffeeModel)
        .where((item) => item.uniqueId.isNotEmpty)
        .toList();
  }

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
        .map((r) => (r['beverage_unique_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toList();
  }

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

  CoffeeModel _rowToCoffeeModel(Map<String, Object?> row) {
    final uniqueId = (row['beverage_unique_id'] ?? '').toString().trim();
    final parts = uniqueId.split('_');
    final id = parts.length >= 2 ? (int.tryParse(parts.last) ?? 0) : 0;
    final source = _enumOr(
      SourceCategory.values,
      row['source_category']?.toString(),
      uniqueId.startsWith('iced_')
          ? SourceCategory.icedEndpoint
          : SourceCategory.hotEndpoint,
    );

    return CoffeeModel(
      id: id,
      uniqueId: uniqueId,
      title: (row['title'] ?? uniqueId).toString(),
      description: (row['description'] ?? '').toString(),
      ingredients: _decodeIngredients(row['ingredients_json']),
      image: (row['image_url'] ?? '').toString(),
      sourceCategory: source,
      beverageType: _enumOr(
        BeverageType.values,
        row['beverage_type']?.toString(),
        BeverageType.coffee,
      ),
      temperature: _enumOr(
        BeverageTemperature.values,
        row['temperature']?.toString(),
        source == SourceCategory.icedEndpoint
            ? BeverageTemperature.cold
            : BeverageTemperature.hot,
      ),
    );
  }

  static T _enumOr<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  static List<String> _decodeIngredients(Object? raw) {
    final text = raw?.toString().trim() ?? '';
    if (text.isEmpty) return const [];
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        return decoded
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  static String _normalizeCreatedAt(Object? raw) {
    final ms = raw is int ? raw : int.tryParse((raw ?? '').toString().trim());
    if (ms != null) {
      return DateTime.fromMillisecondsSinceEpoch(ms).toIso8601String();
    }
    final text = (raw ?? '').toString().trim();
    return text.isNotEmpty ? text : DateTime.now().toIso8601String();
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
