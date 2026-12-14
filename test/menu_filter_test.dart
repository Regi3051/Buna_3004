import 'dart:convert';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/auth_provider.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/providers/filter_provider.dart';
import 'package:buna_3004/screens/menu/menu_screen.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:buna_3004/services/firebase_auth_service.dart';
import 'package:buna_3004/widgets/beverage_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_gateway.dart';

MockClient _createFilterTestMockClient() {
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
          {
            'id': 14,
            'title': 'Iced Latte',
            'description': 'Espresso poured over ice',
            'ingredients': ['Espresso', 'Ice', 'Milk'],
            'image': '',
          },
          {
            'id': 18,
            'title': 'Orange Juice',
            'description': 'Fresh orange juice served over ice',
            'ingredients': ['Fresh oranges', 'Ice'],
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
            'id': 3,
            'title': 'Cold Brew',
            'description': 'Cold steeped coffee',
            'ingredients': ['Long steeped coffee', 'Ice'],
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

  group('FilterProvider 9 kombinasi filter', () {
    test('menguji seluruh 9 kombinasi filter tanpa mengubah data asli API', () async {
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createFilterTestMockClient()),
      );
      await coffeeProvider.fetchAllBeverages();
      final filterProvider = FilterProvider();

      expect(coffeeProvider.beverages.length, 5);
      expect(filterProvider.hasActiveFilter, isFalse);
      expect(filterProvider.activeFilterCount, 0);

      final expectedTitles =
          <(BeverageTypeFilter, TemperatureFilter), List<String>>{
        (BeverageTypeFilter.all, TemperatureFilter.all): [
          'Black Coffee',
          'Hot Chocolate',
          'Iced Latte',
          'Orange Juice',
          'Cold Brew',
        ],
        (BeverageTypeFilter.all, TemperatureFilter.hot): [
          'Black Coffee',
          'Hot Chocolate',
        ],
        (BeverageTypeFilter.all, TemperatureFilter.cold): [
          'Iced Latte',
          'Orange Juice',
          'Cold Brew',
        ],
        (BeverageTypeFilter.coffee, TemperatureFilter.all): [
          'Black Coffee',
          'Iced Latte',
          'Cold Brew',
        ],
        (BeverageTypeFilter.coffee, TemperatureFilter.hot): [
          'Black Coffee',
        ],
        (BeverageTypeFilter.coffee, TemperatureFilter.cold): [
          'Iced Latte',
          'Cold Brew',
        ],
        (BeverageTypeFilter.nonCoffee, TemperatureFilter.all): [
          'Hot Chocolate',
          'Orange Juice',
        ],
        (BeverageTypeFilter.nonCoffee, TemperatureFilter.hot): [
          'Hot Chocolate',
        ],
        (BeverageTypeFilter.nonCoffee, TemperatureFilter.cold): [
          'Orange Juice',
        ],
      };

      for (final entry in expectedTitles.entries) {
        final (typeFilter, tempFilter) = entry.key;
        filterProvider.applyFilters(
          typeFilter: typeFilter,
          temperatureFilter: tempFilter,
        );

        expect(
          filterProvider
              .filterBeverages(coffeeProvider.beverages)
              .map((b) => b.title)
              .toList(),
          entry.value,
          reason: 'Kombinasi $typeFilter + $tempFilter',
        );
        // Data asli API tidak berubah
        expect(coffeeProvider.beverages.length, 5);
      }

      filterProvider.resetFilters();
      expect(filterProvider.hasActiveFilter, isFalse);
      expect(filterProvider.activeFilterCount, 0);
      expect(
        filterProvider.filterBeverages(coffeeProvider.beverages).length,
        5,
      );
    });

    test('pilihan saling menggantikan dalam 1 kelompok dan item unknown tetap tampil saat All', () {
      final filterProvider = FilterProvider();

      // Pilih coffee lalu nonCoffee -> hanya nonCoffee yang aktif
      filterProvider.applyFilters(
        typeFilter: BeverageTypeFilter.coffee,
        temperatureFilter: TemperatureFilter.hot,
      );
      expect(filterProvider.typeFilter, BeverageTypeFilter.coffee);
      expect(filterProvider.temperatureFilter, TemperatureFilter.hot);

      filterProvider.applyFilters(
        typeFilter: BeverageTypeFilter.nonCoffee,
        temperatureFilter: TemperatureFilter.cold,
      );
      expect(filterProvider.typeFilter, BeverageTypeFilter.nonCoffee);
      expect(filterProvider.temperatureFilter, TemperatureFilter.cold);

      // Item baru dari API yang belum ada di metadata overrides
      final unknownBeverage = CoffeeModel.fromJson({
        'id': 999,
        'title': 'Mystery Elixir',
        'description': '',
        'ingredients': <String>[],
        'image': '',
      });

      filterProvider.resetFilters();
      final visibleAll = filterProvider.filterBeverages([unknownBeverage]);
      expect(visibleAll.length, 1);
      expect(visibleAll.first.title, 'Mystery Elixir');
    });
  });

  group('MenuScreen Bottom Sheet Filter UI', () {
    Widget buildMenuTestApp(
      CoffeeProvider coffeeProvider,
      FilterProvider filterProvider,
      FavoriteProvider favoriteProvider,
    ) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<CoffeeProvider>.value(value: coffeeProvider),
          ChangeNotifierProvider<FilterProvider>.value(value: filterProvider),
          ChangeNotifierProvider<FavoriteProvider>.value(
            value: favoriteProvider,
          ),
        ],
        child: const MaterialApp(
          home: MenuScreen(),
        ),
      );
    }

    testWidgets(
      'hanya 1 tombol filter, saling menggantikan dalam 1 kelompok, seluruh 9 kombinasi, reset, dan favorite tetap aman',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = createInMemoryDatabaseHelper();
        final coffeeProvider = CoffeeProvider(
          apiService: CoffeeApiService(client: _createFilterTestMockClient()),
        );
        final filterProvider = FilterProvider();
        final favoriteProvider = FavoriteProvider(databaseHelper: db);
        await favoriteProvider.syncUser('uid_filter');
        await favoriteProvider.toggleFavorite('hot_18'); // Orange Juice favorit

        await tester.pumpWidget(
          buildMenuTestApp(coffeeProvider, filterProvider, favoriteProvider),
        );
        await tester.pumpAndSettle();

        // Hanya satu tombol filter dan tidak ada fitur pencarian
        expect(find.byKey(const Key('menu_filter_button')), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        // Awal: badge tidak aktif
        final initialBadge = tester.widget<Badge>(
          find.byKey(const Key('menu_filter_badge')),
        );
        expect(initialBadge.isLabelVisible, isFalse);

        // Buka bottom sheet dan uji eksklusivitas pilihan dalam kelompok
        await tester.tap(find.byKey(const Key('menu_filter_button')));
        await tester.pumpAndSettle();

        expect(find.text('Filter Menu'), findsOneWidget);
        expect(find.text('Jenis Minuman'), findsOneWidget);
        expect(find.text('Suhu Penyajian'), findsOneWidget);

        // Kopi lalu Non-Kopi -> Kopi otomatis nonaktif
        await tester.tap(find.byKey(const Key('filter_type_coffee')));
        await tester.pump();
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_type_coffee')))
              .selected,
          isTrue,
        );
        expect(
          tester
              .widget<ChoiceChip>(
                  find.byKey(const Key('filter_type_non_coffee')))
              .selected,
          isFalse,
        );

        await tester.tap(find.byKey(const Key('filter_type_non_coffee')));
        await tester.pump();
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_type_coffee')))
              .selected,
          isFalse,
        );
        expect(
          tester
              .widget<ChoiceChip>(
                  find.byKey(const Key('filter_type_non_coffee')))
              .selected,
          isTrue,
        );

        // Panas lalu Dingin -> Panas otomatis nonaktif
        await tester.tap(find.byKey(const Key('filter_temp_hot')));
        await tester.pump();
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_temp_hot')))
              .selected,
          isTrue,
        );
        await tester.tap(find.byKey(const Key('filter_temp_cold')));
        await tester.pump();
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_temp_hot')))
              .selected,
          isFalse,
        );
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_temp_cold')))
              .selected,
          isTrue,
        );

        // Uji tombol Reset mengembalikan pilihan ke Semua
        await tester.tap(find.byKey(const Key('filter_reset_button')));
        await tester.pump();
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_type_all')))
              .selected,
          isTrue,
        );
        expect(
          tester.widget<ChoiceChip>(find.byKey(const Key('filter_temp_all')))
              .selected,
          isTrue,
        );
        await tester.tap(find.byKey(const Key('filter_apply_button')));
        await tester.pumpAndSettle();

        // Uji seluruh 9 kombinasi melalui Bottom Sheet UI
        final matrix = <({
          Key typeKey,
          Key tempKey,
          int expectedBadgeCount,
          List<String> expectedVisible,
          List<String> expectedHidden,
        })>[
          (
            typeKey: const Key('filter_type_all'),
            tempKey: const Key('filter_temp_all'),
            expectedBadgeCount: 0,
            expectedVisible: [
              'Black Coffee',
              'Hot Chocolate',
              'Iced Latte',
              'Orange Juice',
              'Cold Brew',
            ],
            expectedHidden: [],
          ),
          (
            typeKey: const Key('filter_type_all'),
            tempKey: const Key('filter_temp_hot'),
            expectedBadgeCount: 1,
            expectedVisible: ['Black Coffee', 'Hot Chocolate'],
            expectedHidden: ['Iced Latte', 'Orange Juice', 'Cold Brew'],
          ),
          (
            typeKey: const Key('filter_type_all'),
            tempKey: const Key('filter_temp_cold'),
            expectedBadgeCount: 1,
            expectedVisible: ['Iced Latte', 'Orange Juice', 'Cold Brew'],
            expectedHidden: ['Black Coffee', 'Hot Chocolate'],
          ),
          (
            typeKey: const Key('filter_type_coffee'),
            tempKey: const Key('filter_temp_all'),
            expectedBadgeCount: 1,
            expectedVisible: ['Black Coffee', 'Iced Latte', 'Cold Brew'],
            expectedHidden: ['Hot Chocolate', 'Orange Juice'],
          ),
          (
            typeKey: const Key('filter_type_coffee'),
            tempKey: const Key('filter_temp_hot'),
            expectedBadgeCount: 2,
            expectedVisible: ['Black Coffee'],
            expectedHidden: [
              'Hot Chocolate',
              'Iced Latte',
              'Orange Juice',
              'Cold Brew',
            ],
          ),
          (
            typeKey: const Key('filter_type_coffee'),
            tempKey: const Key('filter_temp_cold'),
            expectedBadgeCount: 2,
            expectedVisible: ['Iced Latte', 'Cold Brew'],
            expectedHidden: ['Black Coffee', 'Hot Chocolate', 'Orange Juice'],
          ),
          (
            typeKey: const Key('filter_type_non_coffee'),
            tempKey: const Key('filter_temp_all'),
            expectedBadgeCount: 1,
            expectedVisible: ['Hot Chocolate', 'Orange Juice'],
            expectedHidden: ['Black Coffee', 'Iced Latte', 'Cold Brew'],
          ),
          (
            typeKey: const Key('filter_type_non_coffee'),
            tempKey: const Key('filter_temp_hot'),
            expectedBadgeCount: 2,
            expectedVisible: ['Hot Chocolate'],
            expectedHidden: [
              'Black Coffee',
              'Iced Latte',
              'Orange Juice',
              'Cold Brew',
            ],
          ),
          (
            typeKey: const Key('filter_type_non_coffee'),
            tempKey: const Key('filter_temp_cold'),
            expectedBadgeCount: 2,
            expectedVisible: ['Orange Juice'],
            expectedHidden: [
              'Black Coffee',
              'Hot Chocolate',
              'Iced Latte',
              'Cold Brew',
            ],
          ),
        ];

        for (final step in matrix) {
          await tester.tap(find.byKey(const Key('menu_filter_button')));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(step.typeKey));
          await tester.pump();
          await tester.tap(find.byKey(step.tempKey));
          await tester.pump();

          await tester.tap(find.byKey(const Key('filter_apply_button')));
          await tester.pumpAndSettle();

          final badge = tester.widget<Badge>(
            find.byKey(const Key('menu_filter_badge')),
          );
          expect(badge.isLabelVisible, step.expectedBadgeCount > 0);
          if (step.expectedBadgeCount > 0) {
            expect(
              find.descendant(
                of: find.byKey(const Key('menu_filter_badge')),
                matching: find.text('${step.expectedBadgeCount}'),
              ),
              findsOneWidget,
            );
          }

          for (final title in step.expectedVisible) {
            expect(find.text(title), findsOneWidget);
          }
          for (final title in step.expectedHidden) {
            expect(find.text(title), findsNothing);
          }
        }

        // Pastikan status Favorite tidak rusak oleh filter
        expect(favoriteProvider.isFavorite('hot_18'), isTrue);
        expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

        await db.close();
      },
    );

    testWidgets(
      'pergantian akun Firebase langsung memuat Favorite sesuai UID di UI lintas halaman',
      (WidgetTester tester) async {
        final db = createInMemoryDatabaseHelper();
        final gateway = FakeAuthGateway()
          ..seedAccount(
            uid: 'uid_satu',
            fullName: 'Akun Satu',
            email: 'satu@buna.app',
            password: 'password123',
            signedIn: true,
          )
          ..seedAccount(
            uid: 'uid_dua',
            fullName: 'Akun Dua',
            email: 'dua@buna.app',
            password: 'password123',
          );

        final authProvider = AuthProvider(
          authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
        );
        final coffeeProvider = CoffeeProvider(
          apiService: CoffeeApiService(client: _createFilterTestMockClient()),
        );
        final filterProvider = FilterProvider();
        final favoriteProvider = FavoriteProvider(databaseService: db);

        await tester.pumpWidget(
          BunaApp(
            authProvider: authProvider,
            coffeeProvider: coffeeProvider,
            filterProvider: filterProvider,
            favoriteProvider: favoriteProvider,
          ),
        );
        await tester.pumpAndSettle();

        // Akun Satu menandai Black Coffee sebagai Favorite di MenuScreen
        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();
        final blackCoffeeMenuCard = find.ancestor(
          of: find.text('Black Coffee').last,
          matching: find.byType(BeverageCard),
        );
        await tester.tap(
          find.descendant(
            of: blackCoffeeMenuCard,
            matching: find.byIcon(Icons.favorite_border_rounded),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Favorite'));
        await tester.pumpAndSettle();
        expect(find.text('Black Coffee'), findsOneWidget);

        // Logout lalu login dengan Akun Dua -> Favorite Akun Satu tidak tampil
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('logout_button')));
        await tester.tap(find.byKey(const Key('logout_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('logout_confirm_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'dua@buna.app',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'password123',
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Favorite'));
        await tester.pumpAndSettle();
        expect(find.text('No Favorites Yet'), findsOneWidget);
        expect(find.text('Black Coffee'), findsNothing);

        await db.close();
        await gateway.dispose();
      },
    );
  });
}
