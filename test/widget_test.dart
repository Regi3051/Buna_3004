import 'dart:convert';

import 'package:buna_3004/main.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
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

MockClient _createSampleApiMockClient() {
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
            'description': 'Warm chocolate milk',
            'ingredients': ['Chocolate', 'Milk'],
            'image': '',
          },
          {
            'id': 14,
            'title': 'Iced Latte',
            'description': 'Espresso over ice',
            'ingredients': ['Espresso', 'Ice', 'Milk'],
            'image': '',
          },
          {
            'id': 18,
            'title': 'Orange Juice',
            'description': 'Fresh cold orange juice',
            'ingredients': ['Fresh oranges', 'Ice'],
            'image': '',
          },
          {
            'id': 11,
            'title': 'Matcha Latte',
            'description': 'Creamy matcha drink',
            'ingredients': ['Matcha powder', 'Milk'],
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
            'description': 'Slow steeped iced coffee',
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

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();
    expect(find.text('Email tidak boleh kosong.'), findsOneWidget);
    expect(find.text('Password tidak boleh kosong.'), findsOneWidget);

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
    final mockClient =
        MockClient((_) async => http.Response(jsonEncode([]), 200));
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: mockClient),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register_submit_button')), findsOneWidget);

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

    await tester.enterText(
      find.byKey(const Key('register_confirm_password_field')),
      'kopi1234',
    );
    await tester.tap(find.byKey(const Key('register_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(
      find.text('Pendaftaran berhasil! Silakan login dengan akun Anda.'),
      findsOneWidget,
    );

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

    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'kopi1234',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Halo, Siti Aminah'), findsOneWidget);
    expect(find.text('Good Coffee, Good Mood'), findsOneWidget);
    expect(find.text('Find your perfect sip'), findsOneWidget);
    expect(find.text('Explore Menu'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('siti@buna.app'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('logout_button')));
    await tester.tap(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout_confirm_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
  });

  testWidgets('Home, Menu GridView 2 kolom, DetailScreen, dan Bottom Navigation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _loginMockUser();
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: _createSampleApiMockClient()),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
    await tester.pumpAndSettle();

    // Verifikasi HomeScreen
    expect(find.text('Halo, Tester Buna'), findsOneWidget);
    expect(find.text('Good Coffee, Good Mood'), findsOneWidget);
    expect(find.text('Find your perfect sip'), findsOneWidget);
    expect(find.text('Featured Beverages'), findsOneWidget);
    expect(find.text('Popular Beverages'), findsOneWidget);
    expect(find.byKey(const Key('explore_menu_button')), findsOneWidget);

    // Tekan Explore Menu -> berpindah ke tab Menu
    await tester.tap(find.byKey(const Key('explore_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Menu Minuman'), findsOneWidget);
    final menuGridFinder = find.descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(GridView),
    );
    expect(menuGridFinder, findsWidgets);

    final gridView = tester.widget<GridView>(menuGridFinder.last);
    final delegate =
        gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);

    // Pastikan kartu menampilkan nama, label Coffee/Non-Coffee, Hot/Iced, dan ikon Favorite
    expect(find.byType(BeverageCard), findsWidgets);
    expect(find.text('Black Coffee'), findsWidgets);
    expect(find.text('Coffee'), findsWidgets);
    expect(find.text('Non-Coffee'), findsWidgets);
    expect(find.text('Hot'), findsWidgets);
    expect(find.text('Iced'), findsWidgets);
    expect(find.byIcon(Icons.favorite_border_rounded), findsWidgets);

    // Pilih kartu minuman -> navigasi ke halaman Detail
    final cardFinder = find.ancestor(
      of: find.text('Hot Chocolate').last,
      matching: find.byType(BeverageCard),
    );
    await tester.tap(cardFinder.last);
    await tester.pumpAndSettle();

    expect(find.byType(BeverageDetailScreen), findsOneWidget);
    expect(find.text('Warm chocolate milk'), findsOneWidget);
    expect(find.text('Chocolate'), findsOneWidget);
    expect(find.text('Milk'), findsOneWidget);

    // Kembali dari Detail dan uji tab Favorite + Profile
    await tester.tap(find.byKey(const Key('detail_back_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();
    expect(find.text('My Favorites'), findsOneWidget);
    expect(find.text('No Favorites Yet'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Tester Buna'), findsWidgets);
  });

  testWidgets('MenuScreen menangani error, retry, ingredients kosong, dan image fallback', (
    WidgetTester tester,
  ) async {
    await _loginMockUser();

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

    await tester.tap(find.byKey(const Key('explore_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba Lagi').last);
    await tester.pumpAndSettle();

    expect(find.text('Black Coffee'), findsWidgets);
    expect(find.text('Gambar tidak tersedia'), findsWidgets);

    // Buka detail untuk memastikan penanganan ingredients kosong pada DetailScreen
    await tester.tap(
      find.ancestor(
        of: find.text('Black Coffee').last,
        matching: find.byType(BeverageCard),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bahan belum tersedia.'), findsOneWidget);
  });

  testWidgets('MenuScreen menampilkan empty state saat API mengembalikan daftar kosong', (
    WidgetTester tester,
  ) async {
    await _loginMockUser();

    final mockClient =
        MockClient((_) async => http.Response(jsonEncode([]), 200));
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: mockClient),
    );

    await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('explore_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Menu Masih Kosong'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsWidgets);
  });
}
