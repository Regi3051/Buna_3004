import 'dart:convert';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/services/auth_service.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Menampilkan LoginScreen saat pengguna belum login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BunaApp());
    await tester.pumpAndSettle();

    expect(find.text('Buna'), findsOneWidget);
    expect(find.text('"Find Your Perfect Sip"'), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(find.byKey(const Key('go_to_register_button')), findsOneWidget);
  });

  testWidgets('Validasi form Login dan toggle show/hide password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BunaApp());
    await tester.pumpAndSettle();

    // Submit kosong memunculkan pesan validasi
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();
    expect(find.text('Email tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Password tidak boleh kosong.'), findsOneWidget);

    // Format email salah
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'email-tidak-valid',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'rahasia123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();
    expect(find.text('Format email tidak valid.'), findsOneWidget);

    // Cek toggle show/hide password
    final passwordEditable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('login_password_field')),
        matching: find.byType(EditableText),
      ),
    );
    expect(passwordEditable.obscureText, isTrue);

    await tester.tap(find.byKey(const Key('login_toggle_password')));
    await tester.pump();

    final toggledEditable = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('login_password_field')),
        matching: find.byType(EditableText),
      ),
    );
    expect(toggledEditable.obscureText, isFalse);
  });

  testWidgets('Alur Register, validasi, login salah, login benar, dan logout', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((_) async => http.Response(jsonEncode([]), 200));
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: mockClient),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
    await tester.pumpAndSettle();

    // Pindah ke RegisterScreen
    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register_submit_button')), findsOneWidget);

    // Uji validasi konfirmasi password tidak sama
    await tester.enterText(
      find.byKey(const Key('register_fullname_field')),
      'Siti Aminah',
    );
    await tester.enterText(
      find.byKey(const Key('register_email_field')),
      'siti@buna.app',
    );
    await tester.enterText(
      find.byKey(const Key('register_password_field')),
      'kopi1234',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm_password_field')),
      'kopi9999',
    );
    await tester.tap(find.byKey(const Key('register_submit_button')));
    await tester.pump();
    expect(
      find.text('Password dan konfirmasi password tidak sama.'),
      findsOneWidget,
    );

    // Perbaiki konfirmasi password lalu daftar
    await tester.enterText(
      find.byKey(const Key('register_confirm_password_field')),
      'kopi1234',
    );
    await tester.tap(find.byKey(const Key('register_submit_button')));
    await tester.pumpAndSettle();

    // Kembali ke LoginScreen dan muncul notifikasi berhasil
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(
      find.text('Pendaftaran berhasil! Silakan login dengan akun Anda.'),
      findsOneWidget,
    );

    // Uji login dengan password salah
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'siti@buna.app',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'salah123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text('Email atau password salah.'), findsOneWidget);

    // Uji login dengan akun benar -> masuk ke MainNavigationScreen
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'kopi1234',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Jelajahi Menu'), findsOneWidget);

    // Buka tab Profile, cek nama & email, lalu logout
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('siti@buna.app'), findsOneWidget);

    await tester.tap(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();

    // Kembali ke LoginScreen setelah logout
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
  });

  testWidgets('MenuScreen menangani error, retry, ingredients kosong, dan image fallback', (
    WidgetTester tester,
  ) async {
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

    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: mockClient),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
    await tester.pumpAndSettle();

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

    final mockClient = MockClient((_) async => http.Response(jsonEncode([]), 200));
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: mockClient),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jelajahi Menu'));
    await tester.pumpAndSettle();

    expect(find.text('Menu Masih Kosong'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsOneWidget);
  });
}
