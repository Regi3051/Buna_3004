import 'dart:async';
import 'dart:convert';

import 'package:buna_3004/models/coffee_model.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/providers/filter_provider.dart';
import 'package:buna_3004/screens/menu/menu_screen.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_gateway.dart';

void main() {
  group('CoffeeApiService', () {
    test('getAllBeverages menggabungkan endpoint hot dan iced tanpa bentrokan ID', () async {
      final mockClient = MockClient((request) async {
        if (request.url.toString() == CoffeeApiService.hotEndpointUrl) {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'title': 'Black Coffee',
                'description': 'Hot black coffee',
                'ingredients': ['Coffee'],
                'image': 'https://example.com/1.jpg',
              },
              {
                'id': 18,
                'title': 'Orange Juice',
                'description': 'Served cold over ice',
                'ingredients': ['Fresh oranges', 'Ice'],
                'image': 'https://example.com/18.jpg',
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
                'image': 'https://example.com/iced1.jpg',
              },
            ]),
            200,
          );
        }

        return http.Response('Not Found', 404);
      });

      final service = CoffeeApiService(client: mockClient);
      final beverages = await service.getAllBeverages();

      expect(beverages.length, 3);
      expect(beverages.map((b) => b.uniqueId), ['hot_1', 'hot_18', 'iced_1']);
      expect(beverages[1].beverageType, BeverageType.nonCoffee);
      expect(beverages[1].temperature, BeverageTemperature.cold);
    });

    test('melempar CoffeeApiException saat status HTTP gagal', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Server Error', 500),
      );
      final service = CoffeeApiService(client: mockClient);

      expect(
        () => service.getHotBeverages(),
        throwsA(isA<CoffeeApiException>()),
      );
    });

    test('melempar CoffeeApiException saat request timeout', () async {
      final mockClient = MockClient((_) async {
        throw TimeoutException('Timed out');
      });
      final service = CoffeeApiService(client: mockClient);

      expect(
        () => service.getIcedBeverages(),
        throwsA(isA<CoffeeApiException>()),
      );
    });

    test('simulasi internet dinonaktifkan (ClientException) melempar pesan koneksi jelas', () async {
      final mockClient = MockClient((_) async {
        throw http.ClientException('SocketException: Failed host lookup');
      });
      final service = CoffeeApiService(client: mockClient);

      await expectLater(
        () => service.getAllBeverages(),
        throwsA(
          isA<CoffeeApiException>().having(
            (e) => e.message,
            'message',
            contains('Periksa koneksi internet Anda'),
          ),
        ),
      );
    });

    test('respons API kosong menghasilkan CoffeeLoadStatus.empty dan retry/refresh memulihkan data', () async {
      var mode = 'empty';
      final mockClient = MockClient((request) async {
        if (mode == 'offline') {
          throw http.ClientException('No route to host');
        }
        if (mode == 'empty') {
          return http.Response(jsonEncode([]), 200);
        }
        if (request.url.toString() == CoffeeApiService.hotEndpointUrl) {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'title': 'Café au Lait',
                'description': 'Hot coffee with steamed milk',
                'ingredients': ['Coffee', 'Milk'],
                'image': 'https://example.com/cafe.jpg',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final provider = CoffeeProvider(
        apiService: CoffeeApiService(client: mockClient),
      );

      // 1. Empty state
      await provider.fetchAllBeverages();
      expect(provider.status, CoffeeLoadStatus.empty);
      expect(provider.beverages, isEmpty);

      // 2. Offline -> Error state
      mode = 'offline';
      await provider.retry();
      expect(provider.status, CoffeeLoadStatus.error);
      expect(provider.errorMessage, contains('Periksa koneksi internet Anda'));

      // 3. Internet aktif kembali -> Retry memulihkan data dan UTF-8
      mode = 'loaded';
      await provider.retry();
      expect(provider.status, CoffeeLoadStatus.loaded);
      expect(provider.beverages.length, 1);
      expect(provider.beverages.first.title, 'Café au Lait');
    });
  });

  group('W4 UI empat keadaan data dan tombol Refresh pada MenuScreen', () {
    testWidgets('menampilkan loading, error + Coba Lagi, empty + Muat Ulang, dan refresh saat loaded', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final db = createInMemoryDatabaseHelper();
      final favoriteProvider = FavoriteProvider(databaseService: db);
      await favoriteProvider.syncUser('uid_w4');

      var phase = 'loading';
      final loadingGate = Completer<void>();
      final mockClient = MockClient((request) async {
        if (phase == 'loading') {
          await loadingGate.future;
          throw http.ClientException('Connection refused');
        }
        if (phase == 'offline') {
          throw http.ClientException('Connection refused');
        }
        if (phase == 'empty') {
          return http.Response(jsonEncode([]), 200);
        }
        if (request.url.toString() == CoffeeApiService.hotEndpointUrl) {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'title': phase == 'refreshed' ? 'Updated Latte' : 'Initial Latte',
                'description': 'Coffee with steamed milk',
                'ingredients': ['Espresso', 'Milk'],
                'image': '',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: mockClient),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CoffeeProvider>.value(value: coffeeProvider),
            ChangeNotifierProvider<FilterProvider>(
              create: (_) => FilterProvider(),
            ),
            ChangeNotifierProvider<FavoriteProvider>.value(
              value: favoriteProvider,
            ),
          ],
          child: const MaterialApp(home: MenuScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // 0. Loading State tampil saat API sedang dimuat
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat katalog minuman...'), findsOneWidget);

      phase = 'offline';
      loadingGate.complete();
      await tester.pumpAndSettle();

      // 1. Error State -> Coba Lagi
      expect(find.text('Gagal Memuat Data'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      // 2. Retry menghasilkan Empty State -> Muat Ulang
      phase = 'empty';
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Menu Masih Kosong'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);

      // 3. Muat Ulang menghasilkan Data State
      phase = 'loaded';
      await tester.tap(find.text('Muat Ulang'));
      await tester.pumpAndSettle();
      expect(find.text('Initial Latte'), findsOneWidget);

      // 4. Tombol Refresh memperbarui data dari API
      phase = 'refreshed';
      await tester.tap(find.byKey(const Key('menu_refresh_button')));
      await tester.pumpAndSettle();
      expect(find.text('Updated Latte'), findsOneWidget);

      await db.close();
    });
  });
}
