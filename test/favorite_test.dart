import 'dart:convert';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/auth_provider.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/menu/beverage_detail_screen.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:buna_3004/services/firebase_auth_service.dart';
import 'package:buna_3004/widgets/beverage_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      await tester.pumpAndSettle();

      expect(find.text('No Favorites Yet'), findsOneWidget);

      await db.close();
      await gateway.dispose();
    });
  });
}
