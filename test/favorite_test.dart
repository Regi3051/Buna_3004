import 'dart:convert';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/auth_provider.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/menu/beverage_detail_screen.dart';
import 'package:buna_3004/services/auth_service.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:buna_3004/widgets/beverage_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loginMockUser() async {
  final authService = AuthService();
  await authService.register(
    fullName: 'Tester Buna',
    email: 'tester@buna.app',
    password: 'password123',
  );
  await authService.login(
    email: 'tester@buna.app',
    password: 'password123',
  );
}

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

  group('FavoriteProvider penyimpanan lokal', () {
    test('menambah, menghapus, dan menyimpan uniqueId di SharedPreferences', () async {
      final provider = FavoriteProvider();
      await provider.loadFavorites();
      expect(provider.favoriteIds, isEmpty);

      // id 1 dari hotEndpoint (hot_1) dan icedEndpoint (iced_1) tidak saling bertabrakan
      await provider.toggleFavorite('hot_1');
      await provider.toggleFavorite('iced_1');

      expect(provider.isFavorite('hot_1'), isTrue);
      expect(provider.isFavorite('iced_1'), isTrue);

      // Simulasi aplikasi ditutup dan dibuka kembali dengan instance baru
      final reopenedProvider = FavoriteProvider();
      await reopenedProvider.loadFavorites();
      expect(reopenedProvider.isFavorite('hot_1'), isTrue);
      expect(reopenedProvider.isFavorite('iced_1'), isTrue);

      // Hapus salah satu
      await reopenedProvider.removeFavorite('hot_1');
      expect(reopenedProvider.isFavorite('hot_1'), isFalse);
      expect(reopenedProvider.isFavorite('iced_1'), isTrue);

      final afterDeleteProvider = FavoriteProvider();
      await afterDeleteProvider.loadFavorites();
      expect(afterDeleteProvider.favoriteIds, ['iced_1']);
    });

    test('data Favorite tidak terhapus saat pengguna logout', () async {
      final authProvider = AuthProvider();
      final favoriteProvider = FavoriteProvider();

      await AuthService().register(
        fullName: 'Buna User',
        email: 'user@buna.app',
        password: 'password123',
      );
      await authProvider.login(
        email: 'user@buna.app',
        password: 'password123',
      );
      await favoriteProvider.toggleFavorite('hot_9');
      expect(favoriteProvider.isFavorite('hot_9'), isTrue);

      await authProvider.logout();

      final reloadedFavorites = FavoriteProvider();
      await reloadedFavorites.loadFavorites();
      expect(reloadedFavorites.isFavorite('hot_9'), isTrue);
    });

    test('filterFavorites mengembalikan CoffeeModel sesuai uniqueId', () async {
      final provider = FavoriteProvider();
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
    });
  });

  group('Sinkronisasi Favorite antar Home, Menu, Detail, dan FavoriteScreen', () {
    testWidgets('empty state, tambah, sinkronisasi warna/ikon, navigasi detail, dan hapus langsung', (
      WidgetTester tester,
    ) async {
      await _loginMockUser();
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createFavoritesApiMockClient()),
      );

      await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
      await tester.pumpAndSettle();

      // 1. Cek empty state di tab Favorite
      await tester.tap(find.text('Favorite'));
      await tester.pumpAndSettle();
      expect(find.text('My Favorites'), findsOneWidget);
      expect(find.text('No Favorites Yet'), findsOneWidget);
      expect(
        find.text('Save your favorite drinks and find them here.'),
        findsOneWidget,
      );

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

      final blackHeartBefore = tester.widget<Icon>(
        find.descendant(
          of: blackCoffeeMenuCard,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
      );
      await tester.tap(
        find.descendant(
          of: blackCoffeeMenuCard,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
      );
      await tester.pumpAndSettle();

      final blackHeartAfter = tester.widget<Icon>(
        find.descendant(
          of: blackCoffeeMenuCard,
          matching: find.byIcon(Icons.favorite_rounded),
        ),
      );
      expect(blackHeartAfter.color, isNot(blackHeartBefore.color));

      await tester.tap(
        find.descendant(
          of: icedCoffeeMenuCard,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
      );
      await tester.pumpAndSettle();

      // 3. Pastikan tersinkron di Home dan Detail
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

      // Buka Detail dari Home dan toggle hapus Black Coffee
      await tester.tap(blackCoffeeHomeCard);
      await tester.pumpAndSettle();
      expect(find.byType(BeverageDetailScreen), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('detail_favorite_button')),
          matching: find.byIcon(Icons.favorite_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('detail_favorite_button')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('detail_favorite_button')),
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
        findsOneWidget,
      );

      // Kembali -> Home card langsung ikut berubah jadi tidak aktif
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: blackCoffeeHomeCard,
          matching: find.byIcon(Icons.favorite_border_rounded),
        ),
        findsOneWidget,
      );

      // 4. Buka tab Favorite -> tersisa Iced Coffee dalam GridView 2 kolom
      await tester.tap(find.text('Favorite'));
      await tester.pumpAndSettle();

      expect(find.text('Iced Coffee'), findsWidgets);
      final favoriteGrid = tester.widget<GridView>(
        find.descendant(
          of: find.byType(IndexedStack),
          matching: find.byType(GridView),
        ).last,
      );
      final delegate =
          favoriteGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);

      // Buka Detail dari FavoriteScreen
      final icedFavCard = find.ancestor(
        of: find.text('Iced Coffee').last,
        matching: find.byType(BeverageCard),
      );
      await tester.tap(icedFavCard);
      await tester.pumpAndSettle();
      expect(find.byType(BeverageDetailScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      // Hapus Iced Coffee dengan ikon hapus di FavoriteScreen -> langsung kosong
      await tester.tap(
        find.descendant(
          of: icedFavCard,
          matching: find.byIcon(Icons.delete_outline_rounded),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Favorites Yet'), findsOneWidget);
    });
  });
}
