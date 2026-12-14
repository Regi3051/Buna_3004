import 'dart:convert';
import 'dart:io';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/auth_provider.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/favorite/favorite_screen.dart';
import 'package:buna_3004/screens/menu/beverage_detail_screen.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:buna_3004/services/firebase_auth_service.dart';
import 'package:buna_3004/services/local_database_service.dart';
import 'package:buna_3004/widgets/beverage_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/fake_auth_gateway.dart';

MockClient _createFavoritesApiMockClient() {
  return MockClient((request) async {
    if (request.url.toString() == CoffeeApiService.hotEndpointUrl) {
      return http.Response(
        jsonEncode([
          {
            'id': 1,
            'title': 'Black Coffee',
            'description': 'Hot black coffee',
            'ingredients': ['Coffee'],
            'image': '',
          },
          {
            'id': 9,
            'title': 'Hot Chocolate',
            'description': 'Warm chocolate drink',
            'ingredients': ['Chocolate', 'Milk'],
            'image': '',
          },
        ]),
        200,
      );
    }

    if (request.url.toString() == CoffeeApiService.icedEndpointUrl) {
      return http.Response(
        jsonEncode([
          {
            'id': 1,
            'title': 'Iced Coffee',
            'description': 'Coffee with ice',
            'ingredients': ['Coffee', 'Ice'],
            'image': '',
          },
        ]),
        200,
      );
    }

    return http.Response(jsonEncode([]), 200);
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FavoriteProvider penyimpanan SQLite per Firebase UID', () {
    test('memisahkan Favorite antar UID dan tetap tersimpan saat logout', () async {
      final db = createInMemoryDatabaseHelper();
      final provider = FavoriteProvider(databaseHelper: db);

      // Akun A menambahkan hot_1 dan iced_1
      await provider.syncUser('uid_A');
      await provider.toggleFavorite('hot_1');
      await provider.toggleFavorite('iced_1');
      expect(provider.favoriteIds, ['hot_1', 'iced_1']);

      // Akun B tidak melihat favorite milik Akun A
      await provider.syncUser('uid_B');
      expect(provider.favoriteIds, isEmpty);
      await provider.toggleFavorite('hot_9');
      expect(provider.favoriteIds, ['hot_9']);

      // Logout mengosongkan memori tanpa menghapus baris SQLite
      await provider.syncUser(null);
      expect(provider.favoriteIds, isEmpty);

      // Login kembali sebagai Akun A -> favorite Akun A utuh
      final reopenedProvider = FavoriteProvider(databaseHelper: db);
      await reopenedProvider.syncUser('uid_A');
      expect(reopenedProvider.favoriteIds, ['hot_1', 'iced_1']);

      // Hapus salah satu
      await reopenedProvider.removeFavorite('hot_1');
      expect(reopenedProvider.favoriteIds, ['iced_1']);

      await db.close();
    });

    test('filterFavorites mengembalikan CoffeeModel sesuai uniqueId', () async {
      final db = createInMemoryDatabaseHelper();
      final provider = FavoriteProvider(databaseHelper: db);
      await provider.syncUser('uid_1');
      await provider.toggleFavorite('iced_1');

      const items = [
        CoffeeModel(
          id: 1,
          uniqueId: 'hot_1',
          title: 'Black Coffee',
          description: '',
          ingredients: [],
          image: '',
          sourceCategory: SourceCategory.hotEndpoint,
          beverageType: BeverageType.coffee,
          temperature: BeverageTemperature.hot,
        ),
        CoffeeModel(
          id: 1,
          uniqueId: 'iced_1',
          title: 'Iced Coffee',
          description: '',
          ingredients: [],
          image: '',
          sourceCategory: SourceCategory.icedEndpoint,
          beverageType: BeverageType.coffee,
          temperature: BeverageTemperature.cold,
        ),
      ];

      final filtered = provider.filterFavorites(items);
      expect(filtered.length, 1);
      expect(filtered.first.uniqueId, 'iced_1');

      await db.close();
    });

    test('LocalDatabaseService CRUD, skema lengkap, parameter query, dan unique constraint', () async {
      final db = createInMemoryDatabaseHelper();
      const espresso = CoffeeModel(
        id: 5,
        uniqueId: 'hot_5',
        title: "Espresso'; DROP TABLE favorites; --",
        description: 'Rich espresso shot',
        ingredients: ['Espresso'],
        image: 'https://example.com/espresso.jpg',
        sourceCategory: SourceCategory.hotEndpoint,
        beverageType: BeverageType.coffee,
        temperature: BeverageTemperature.hot,
      );

      await db.insertFavorite(userUid: 'uid_alpha', beverage: espresso);
      // Insert duplikat dengan UID dan beverage_unique_id sama tidak menggandakan baris.
      await db.insertFavorite(userUid: 'uid_alpha', beverage: espresso);

      final rowsAlpha = await db.getFavorites('uid_alpha');
      expect(rowsAlpha.length, 1);
      expect(rowsAlpha.first.uniqueId, 'hot_5');
      expect(rowsAlpha.first.title, espresso.title);
      expect(rowsAlpha.first.description, 'Rich espresso shot');
      expect(rowsAlpha.first.ingredients, ['Espresso']);
      expect(rowsAlpha.first.image, 'https://example.com/espresso.jpg');
      expect(rowsAlpha.first.beverageType, BeverageType.coffee);
      expect(rowsAlpha.first.temperature, BeverageTemperature.hot);
      expect(rowsAlpha.first.sourceCategory, SourceCategory.hotEndpoint);

      // Verifikasi kolom skema tabel favorites
      final sqliteDb = await db.database;
      final columnsInfo = await sqliteDb.rawQuery('PRAGMA table_info(favorites)');
      final colNames = columnsInfo.map((c) => c['name'].toString()).toSet();
      expect(
        colNames,
        containsAll([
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
        ]),
      );

      await db.deleteFavorite(userUid: 'uid_alpha', beverageUniqueId: 'hot_5');
      expect(await db.getFavorites('uid_alpha'), isEmpty);

      await db.close();
    });

    test('onUpgrade memigrasikan tabel favorites versi 1 ke versi 2 tanpa kehilangan data', () async {
      sqfliteFfiInit();
      final tempDir = await Directory.systemTemp.createTemp('buna_upgrade_test_');
      final dbPath = p.join(tempDir.path, 'upgrade_test.db');

      try {
        final v1Db = await databaseFactoryFfiNoIsolate.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 1,
            singleInstance: false,
            onCreate: (db, version) async {
              await db.execute('''
                CREATE TABLE favorites (
                  user_uid TEXT NOT NULL,
                  beverage_unique_id TEXT NOT NULL,
                  created_at INTEGER NOT NULL,
                  PRIMARY KEY (user_uid, beverage_unique_id)
                )
              ''');
              await db.insert('favorites', {
                'user_uid': 'uid_legacy',
                'beverage_unique_id': 'iced_2',
                'created_at': 1700000000000,
              });
            },
          ),
        );
        await v1Db.close();

        final upgradedService = LocalDatabaseService(
          databaseFactoryOverride: databaseFactoryFfiNoIsolate,
          databasePathOverride: dbPath,
          databaseVersion: 2,
        );
        final favorites = await upgradedService.getFavorites('uid_legacy');
        expect(favorites.length, 1);
        expect(favorites.first.uniqueId, 'iced_2');
        expect(favorites.first.sourceCategory, SourceCategory.icedEndpoint);

        await upgradedService.close();
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('Favorite tetap tersedia setelah aplikasi ditutup dan dibuka kembali (file SQLite)', () async {
      sqfliteFfiInit();
      final tempDir = await Directory.systemTemp.createTemp('buna_persist_test_');
      final dbPath = p.join(tempDir.path, LocalDatabaseService.dbName);

      try {
        final firstSessionDb = LocalDatabaseService(
          databaseFactoryOverride: databaseFactoryFfiNoIsolate,
          databasePathOverride: dbPath,
        );
        final firstProvider = FavoriteProvider(databaseService: firstSessionDb);
        await firstProvider.syncUser('uid_persist');
        await firstProvider.toggleFavorite(
          'hot_1',
          beverage: const CoffeeModel(
            id: 1,
            uniqueId: 'hot_1',
            title: 'Black Coffee',
            description: 'Classic black coffee',
            ingredients: ['Coffee'],
            image: '',
            sourceCategory: SourceCategory.hotEndpoint,
            beverageType: BeverageType.coffee,
            temperature: BeverageTemperature.hot,
          ),
        );
        await firstSessionDb.close();

        // Buka ulang service & provider seolah aplikasi dibuka kembali.
        final reopenedDb = LocalDatabaseService(
          databaseFactoryOverride: databaseFactoryFfiNoIsolate,
          databasePathOverride: dbPath,
        );
        final reopenedProvider = FavoriteProvider(databaseService: reopenedDb);
        await reopenedProvider.syncUser('uid_persist');

        expect(reopenedProvider.favorites.length, 1);
        expect(reopenedProvider.favorites.first.title, 'Black Coffee');
        expect(reopenedProvider.favorites.first.description, 'Classic black coffee');

        await reopenedDb.close();
      } finally {
        await tempDir.delete(recursive: true);
      }
    });

    test('migrasi satu kali dari SharedPreferences mempertahankan data saat API belum tersedia lalu melengkapinya saat API hadir', () async {
      SharedPreferences.setMockInitialValues({
        'favorite_ids': ['hot_1', 'iced_1'],
      });

      final db = createInMemoryDatabaseHelper();
      final provider = FavoriteProvider(databaseService: db);

      // 1. Login saat API belum tersedia -> data placeholder masuk SQLite,
      //    SharedPreferences lama TIDAK dihapus dan migrationNotice dijelaskan.
      await provider.syncUser('uid_migrasi');
      expect(provider.favoriteIds, ['hot_1', 'iced_1']);
      expect(provider.hasPendingLegacyMigration, isTrue);
      expect(provider.migrationNotice, isNotNull);

      final prefsWhileOffline = await SharedPreferences.getInstance();
      expect(prefsWhileOffline.getStringList('favorite_ids'), ['hot_1', 'iced_1']);

      // 2. Data API tersedia -> informasi dilengkapi, terverifikasi di SQLite,
      //    dan data SharedPreferences lama dihapus.
      await provider.updateCatalog(const [
        CoffeeModel(
          id: 1,
          uniqueId: 'hot_1',
          title: 'Black Coffee',
          description: 'Rich hot black coffee',
          ingredients: ['Coffee'],
          image: 'https://example.com/hot1.png',
          sourceCategory: SourceCategory.hotEndpoint,
          beverageType: BeverageType.coffee,
          temperature: BeverageTemperature.hot,
        ),
        CoffeeModel(
          id: 1,
          uniqueId: 'iced_1',
          title: 'Iced Coffee',
          description: 'Chilled coffee over ice',
          ingredients: ['Coffee', 'Ice'],
          image: 'https://example.com/iced1.png',
          sourceCategory: SourceCategory.icedEndpoint,
          beverageType: BeverageType.coffee,
          temperature: BeverageTemperature.cold,
        ),
      ]);

      expect(provider.hasPendingLegacyMigration, isFalse);
      expect(provider.migrationNotice, isNull);
      expect(provider.favorites.map((e) => e.title).toList(), [
        'Black Coffee',
        'Iced Coffee',
      ]);

      final prefsAfterComplete = await SharedPreferences.getInstance();
      expect(prefsAfterComplete.getStringList('favorite_ids'), isNull);
      expect(
        prefsAfterComplete.getBool(FavoriteProvider.legacyMigrationDoneKey),
        isTrue,
      );

      await db.close();
    });
  });

  group('FavoriteScreen membaca SQLite langsung tanpa API', () {
    testWidgets('menampilkan data lengkap dari SQLite meski daftar API kosong', (
      WidgetTester tester,
    ) async {
      final db = createInMemoryDatabaseHelper();
      await db.insertFavorite(
        userUid: 'uid_offline',
        beverage: const CoffeeModel(
          id: 4,
          uniqueId: 'hot_4',
          title: 'Cappuccino',
          description: 'Espresso with steamed milk foam',
          ingredients: ['Espresso', 'Milk'],
          image: '',
          sourceCategory: SourceCategory.hotEndpoint,
          beverageType: BeverageType.coffee,
          temperature: BeverageTemperature.hot,
        ),
      );

      final favoriteProvider = FavoriteProvider(databaseService: db);
      await favoriteProvider.syncUser('uid_offline');

      await tester.pumpWidget(
        ChangeNotifierProvider<FavoriteProvider>.value(
          value: favoriteProvider,
          child: const MaterialApp(
            home: FavoriteScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cappuccino'), findsOneWidget);
      expect(find.byType(BeverageCard), findsOneWidget);

      await db.close();
    });
  });

  group('Sinkronisasi Favorite dan swipe Dismissible pada FavoriteScreen', () {
    testWidgets('empty state, tambah, sinkronisasi, navigasi detail, dan swipe hapus', (
      WidgetTester tester,
    ) async {
      final db = createInMemoryDatabaseHelper();
      final gateway = FakeAuthGateway()
        ..seedAccount(
          uid: 'uid_tester',
          fullName: 'Tester Buna',
          email: 'tester@buna.app',
          password: 'password123',
          signedIn: true,
        );
      final authProvider = AuthProvider(
        authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
      );
      final favoriteProvider = FavoriteProvider(databaseHelper: db);
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createFavoritesApiMockClient()),
      );

      await tester.pumpWidget(
        BunaApp(
          authProvider: authProvider,
          coffeeProvider: coffeeProvider,
          favoriteProvider: favoriteProvider,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Cek empty state di tab Favorite
      await tester.tap(find.text('Favorite'));
      await tester.pumpAndSettle();
      expect(find.text('My Favorites'), findsOneWidget);
      expect(find.text('No Favorites Yet'), findsOneWidget);

      // 2. Tambah Favorite dari tab Menu (Black Coffee & Iced Coffee)
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();

      final blackCoffeeMenuCard = find.ancestor(
        of: find.text('Black Coffee').last,
        matching: find.byType(BeverageCard),
      );
      final icedCoffeeMenuCard = find.ancestor(
        of: find.text('Iced Coffee').last,
        matching: find.byType(BeverageCard),
      );

      await tester.tap(
        find.descendant(
          of: blackCoffeeMenuCard,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: icedCoffeeMenuCard,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
      );
      await tester.pumpAndSettle();

      // 3. Sinkron di Home & Detail
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      final blackCoffeeHomeCard = find.ancestor(
        of: find.text('Black Coffee').first,
        matching: find.byType(BeverageCard),
      );
      expect(
        find.descendant(
          of: blackCoffeeHomeCard,
          matching: find.byIcon(Icons.favorite_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(blackCoffeeHomeCard);
      await tester.pumpAndSettle();
      expect(find.byType(BeverageDetailScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('detail_favorite_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      // 4. Buka tab Favorite -> hapus Iced Coffee dengan gesture swipe (Dismissible)
      await tester.tap(find.text('Favorite'));
      await tester.pumpAndSettle();
      expect(find.text('Iced Coffee'), findsWidgets);

      await tester.drag(
        find.byKey(const ValueKey('dismiss_fav_iced_1')),
        const Offset(-400, 0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.text('Iced Coffee dihapus dari Favorite'), findsOneWidget);
      expect(find.text('No Favorites Yet'), findsOneWidget);
      expect(await db.getFavoriteIds('uid_tester'), isEmpty);

      // Pastikan data tidak muncul kembali ketika provider dimuat ulang dari SQLite
      final reopenedFavoriteProvider = FavoriteProvider(databaseService: db);
      await reopenedFavoriteProvider.syncUser('uid_tester');
      expect(reopenedFavoriteProvider.favorites, isEmpty);

      await db.close();
      await gateway.dispose();
    });
  });
}
