import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/user_model.dart';

/// Pengelola database SQLite lokal untuk data profil pengguna dan daftar Favorite
/// yang dipisahkan berdasarkan Firebase UID.
class DatabaseHelper {
  DatabaseHelper({
    this.databaseFactoryOverride,
    this.databasePathOverride,
  });

  static final DatabaseHelper instance = DatabaseHelper();

  static const String _dbName = 'buna_catalog.db';
  static const int _dbVersion = 1;

  static const String tableUsers = 'users';
  static const String tableFavorites = 'favorites';

  final DatabaseFactory? databaseFactoryOverride;
  final String? databasePathOverride;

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
        p.join(await factory.getDatabasesPath(), _dbName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        singleInstance: databasePathOverride == null,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $tableUsers (
              uid TEXT PRIMARY KEY,
              full_name TEXT NOT NULL,
              email TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE $tableFavorites (
              user_uid TEXT NOT NULL,
              beverage_unique_id TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              PRIMARY KEY (user_uid, beverage_unique_id)
            )
          ''');
        },
      ),
    );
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

  /// Membaca data pengguna berdasarkan Firebase UID.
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

  /// Mengambil daftar `beverage_unique_id` favorit milik [userUid] tertentu.
  Future<List<String>> getFavoriteIds(String userUid) async {
    if (userUid.isEmpty) return const [];
    final db = await database;
    final rows = await db.query(
      tableFavorites,
      columns: ['beverage_unique_id'],
      where: 'user_uid = ?',
      whereArgs: [userUid],
      orderBy: 'created_at ASC',
    );
    return rows
        .map((row) => (row['beverage_unique_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toList();
  }

  /// Menambahkan minuman favorit untuk [userUid] tertentu.
  Future<void> insertFavorite({
    required String userUid,
    required String beverageUniqueId,
  }) async {
    if (userUid.isEmpty || beverageUniqueId.isEmpty) return;
    final db = await database;
    await db.insert(
      tableFavorites,
      {
        'user_uid': userUid,
        'beverage_unique_id': beverageUniqueId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Menghapus satu minuman favorit milik [userUid] tertentu.
  Future<void> deleteFavorite({
    required String userUid,
    required String beverageUniqueId,
  }) async {
    if (userUid.isEmpty || beverageUniqueId.isEmpty) return;
    final db = await database;
    await db.delete(
      tableFavorites,
      where: 'user_uid = ? AND beverage_unique_id = ?',
      whereArgs: [userUid, beverageUniqueId],
    );
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
