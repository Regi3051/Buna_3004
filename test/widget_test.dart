import 'dart:convert';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('Menampilkan identitas awal aplikasi Buna', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BunaApp());

    expect(find.text('Buna'), findsOneWidget);
    expect(find.text('"Find Your Perfect Sip"'), findsOneWidget);
  });

  testWidgets('MenuScreen menangani error, retry, ingredients kosong, dan image fallback', (
    WidgetTester tester,
  ) async {
    var shouldFail = true;
    final mockClient = MockClient((request) async {
      if (shouldFail) {
        return http.Response('Internal Server Error', 500);
      }

      if (request.url.toString() == CoffeeApiService.hotEndpointUrl) {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'title': 'Black Coffee',
              'description': 'Hot black coffee',
              'ingredients': <String>[],
              'image': '',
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

    await tester.pumpWidget(BunaApp(coffeeProvider: provider));
    await tester.tap(find.text('Jelajahi Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Black Coffee'), findsOneWidget);
    expect(find.text('Bahan: Bahan belum tersedia'), findsOneWidget);
    expect(find.text('Gambar tidak tersedia'), findsOneWidget);
  });

  testWidgets('MenuScreen menampilkan empty state saat API mengembalikan daftar kosong', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((_) async => http.Response(jsonEncode([]), 200));
    final provider = CoffeeProvider(
      apiService: CoffeeApiService(client: mockClient),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: provider));
    await tester.tap(find.text('Jelajahi Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Menu Masih Kosong'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsOneWidget);
  });
}

