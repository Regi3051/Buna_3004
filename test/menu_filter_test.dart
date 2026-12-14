import 'dart:convert';

import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/menu/menu_screen.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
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

  group('CoffeeProvider 9 kombinasi filter', () {
    test('menguji seluruh 9 kombinasi filter tanpa mengubah data asli API', () async {
      final provider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createFilterTestMockClient()),
      );
      await provider.fetchAllBeverages();

      expect(provider.beverages.length, 5);
      expect(provider.hasActiveFilter, isFalse);
      expect(provider.activeFilterCount, 0);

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
        provider.applyFilters(
          typeFilter: typeFilter,
          temperatureFilter: tempFilter,
        );

        expect(
          provider.filteredBeverages.map((b) => b.title).toList(),
          entry.value,
          reason: 'Kombinasi $typeFilter + $tempFilter',
        );
        // Data asli API tidak berubah
        expect(provider.beverages.length, 5);
      }

      provider.resetFilters();
      expect(provider.hasActiveFilter, isFalse);
      expect(provider.activeFilterCount, 0);
      expect(provider.filteredBeverages.length, 5);
    });
  });

  group('MenuScreen Bottom Sheet Filter UI', () {
    Widget buildMenuTestApp(
      CoffeeProvider coffeeProvider,
      FavoriteProvider favoriteProvider,
    ) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<CoffeeProvider>.value(value: coffeeProvider),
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
        final favoriteProvider = FavoriteProvider(databaseHelper: db);
        await favoriteProvider.syncUser('uid_filter');
        await favoriteProvider.toggleFavorite('hot_18'); // Orange Juice favorit

        await tester.pumpWidget(
          buildMenuTestApp(coffeeProvider, favoriteProvider),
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
  });
}
