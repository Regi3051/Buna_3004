import 'dart:convert';

import 'package:buna_3004/core/constants/app_strings.dart';
import 'package:buna_3004/core/themes/app_theme.dart';
import 'package:buna_3004/main.dart';
import 'package:buna_3004/providers/auth_provider.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/providers/filter_provider.dart';
import 'package:buna_3004/screens/menu/beverage_detail_screen.dart';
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

  testWidgets('Menampilkan panduan setup saat konfigurasi Firebase belum tersedia', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BunaApp(firebaseReady: false));
    await tester.pumpAndSettle();

    expect(find.text('Konfigurasi Firebase Diperlukan'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('Menampilkan LoginScreen dengan logo lokal saat belum login', (
    WidgetTester tester,
  ) async {
    final db = createInMemoryDatabaseHelper();
    final gateway = FakeAuthGateway();
    final authProvider = AuthProvider(
      authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
    );

    await tester.pumpWidget(
      BunaApp(
        authProvider: authProvider,
        favoriteProvider: FavoriteProvider(databaseHelper: db),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Buna'), findsOneWidget);
    expect(find.text('"Find Your Perfect Sip"'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

    await db.close();
    await gateway.dispose();
  });

  testWidgets('Validasi form Login dan toggle show/hide password', (
    WidgetTester tester,
  ) async {
    final db = createInMemoryDatabaseHelper();
    final gateway = FakeAuthGateway();
    final authProvider = AuthProvider(
      authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
    );

    await tester.pumpWidget(
      BunaApp(
        authProvider: authProvider,
        favoriteProvider: FavoriteProvider(databaseHelper: db),
      ),
    );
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

    await db.close();
    await gateway.dispose();
  });

  testWidgets('Alur Register, Logout, Login salah, dan Login benar via authStateChanges()', (
    WidgetTester tester,
  ) async {
    final db = createInMemoryDatabaseHelper();
    final gateway = FakeAuthGateway();
    final authProvider = AuthProvider(
      authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
    );
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(
        client: MockClient((_) async => http.Response(jsonEncode([]), 200)),
      ),
    );

    await tester.pumpWidget(
      BunaApp(
        authProvider: authProvider,
        coffeeProvider: coffeeProvider,
        favoriteProvider: FavoriteProvider(databaseHelper: db),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();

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
      'kopi1234',
    );
    await tester.tap(find.byKey(const Key('register_submit_button')));
    await tester.pumpAndSettle();

    // Setelah daftar, authStateChanges() mengarahkan ke MainNavigationScreen
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Halo, Siti Aminah'), findsOneWidget);

    // Tunggu SnackBar pendaftaran selesai menghilang sebelum membuka Profile
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Logout lewat Profile
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout_confirm_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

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

    // Uji login dengan password benar
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'kopi1234',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Siti Aminah'), findsOneWidget);

    await db.close();
    await gateway.dispose();
  });

  testWidgets('Home, Menu GridView 2 kolom, DetailScreen, dan Bottom Navigation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = createInMemoryDatabaseHelper();
    final gateway = FakeAuthGateway()
      ..seedAccount(
        uid: 'uid_1',
        fullName: 'Tester Buna',
        email: 'tester@buna.app',
        password: 'password123',
        signedIn: true,
      );
    final authProvider = AuthProvider(
      authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
    );
    final coffeeProvider = CoffeeProvider(
      apiService: CoffeeApiService(client: _createSampleApiMockClient()),
    );

    await tester.pumpWidget(
      BunaApp(
        authProvider: authProvider,
        coffeeProvider: coffeeProvider,
        favoriteProvider: FavoriteProvider(databaseHelper: db),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Tester Buna'), findsOneWidget);
    expect(find.text('Good Coffee, Good Mood'), findsOneWidget);
    expect(find.text('Find your perfect sip'), findsOneWidget);
    expect(find.text('Featured Beverages'), findsOneWidget);
    expect(find.text('Popular Beverages'), findsOneWidget);

    await tester.tap(find.byKey(const Key('explore_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Menu Minuman'), findsOneWidget);
    final cardFinder = find.ancestor(
      of: find.text('Hot Chocolate').last,
      matching: find.byType(BeverageCard),
    );
    await tester.tap(cardFinder.last);
    await tester.pumpAndSettle();

    expect(find.byType(BeverageDetailScreen), findsOneWidget);
    expect(find.text('Warm chocolate milk'), findsOneWidget);

    await tester.tap(find.byKey(const Key('detail_back_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorite'));
    await tester.pumpAndSettle();
    expect(find.text('My Favorites'), findsOneWidget);
    expect(find.text('No Favorites Yet'), findsOneWidget);

    await db.close();
    await gateway.dispose();
  });

  testWidgets('MenuScreen menangani error, retry, komposisi kosong, dan empty state', (
    WidgetTester tester,
  ) async {
    final db = createInMemoryDatabaseHelper();
    final gateway = FakeAuthGateway()
      ..seedAccount(
        uid: 'uid_1',
        fullName: 'Tester Buna',
        email: 'tester@buna.app',
        password: 'password123',
        signedIn: true,
      );
    final authProvider = AuthProvider(
      authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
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

    await tester.pumpWidget(
      BunaApp(
        authProvider: authProvider,
        coffeeProvider: coffeeProvider,
        favoriteProvider: FavoriteProvider(databaseHelper: db),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('explore_menu_button')));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Data'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba Lagi').last);
    await tester.pumpAndSettle();

    expect(find.text('Black Coffee'), findsWidgets);
    await tester.tap(
      find.ancestor(
        of: find.text('Black Coffee').last,
        matching: find.byType(BeverageCard),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Komposisi belum tersedia.'), findsOneWidget);

    await db.close();
    await gateway.dispose();
  });

  testWidgets(
    'W1: Passing CoffeeModel Menu/Favorite ke Detail, stabilitas IndexedStack, dan navigasi setelah ganti akun',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var apiRequestCount = 0;
      final countingClient = MockClient((request) async {
        apiRequestCount++;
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
            ]),
            200,
          );
        }
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'title': 'Iced Coffee',
              'description': 'Chilled coffee',
              'ingredients': ['Coffee', 'Ice'],
              'image': '',
            },
          ]),
          200,
        );
      });

      final db = createInMemoryDatabaseHelper();
      final gateway = FakeAuthGateway()
        ..seedAccount(
          uid: 'uid_w1_a',
          fullName: 'Pengguna Satu',
          email: 'satu@buna.app',
          password: 'password123',
          signedIn: true,
        )
        ..seedAccount(
          uid: 'uid_w1_b',
          fullName: 'Pengguna Dua',
          email: 'dua@buna.app',
          password: 'password123',
        );

      final authProvider = AuthProvider(
        authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
      );
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: countingClient),
      );
      final favoriteProvider = FavoriteProvider(databaseService: db);

      await tester.pumpWidget(
        BunaApp(
          authProvider: authProvider,
          coffeeProvider: coffeeProvider,
          favoriteProvider: favoriteProvider,
        ),
      );
      await tester.pumpAndSettle();

      // Fetch awal hanya 2 request (hot + iced)
      expect(apiRequestCount, 2);

      // Home -> Menu melalui tombol Explore Menu
      await tester.tap(find.byKey(const Key('explore_menu_button')));
      await tester.pumpAndSettle();

      // Pilih Black Coffee dari Menu -> Detail menampilkan Black Coffee (bukan Hot Chocolate)
      final blackMenuCard = find.ancestor(
        of: find.text('Black Coffee').last,
        matching: find.byType(BeverageCard),
      );
      await tester.tap(blackMenuCard);
      await tester.pumpAndSettle();
      expect(find.byType(BeverageDetailScreen), findsOneWidget);
      expect(find.text('Hot black coffee'), findsOneWidget);
      expect(find.text('Warm chocolate milk'), findsNothing);
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      // Pilih Hot Chocolate dari Menu -> Detail menampilkan Hot Chocolate dan tandai Favorite
      final chocoMenuCard = find.ancestor(
        of: find.text('Hot Chocolate').last,
        matching: find.byType(BeverageCard),
      );
      await tester.tap(chocoMenuCard);
      await tester.pumpAndSettle();
      expect(find.text('Warm chocolate milk'), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail_favorite_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      // Favorite -> Detail tetap membuka objek yang benar
      await tester.tap(find.text('Favorite'));
      await tester.pumpAndSettle();
      final favCard = find.ancestor(
        of: find.text('Hot Chocolate').last,
        matching: find.byType(BeverageCard),
      );
      await tester.tap(favCard);
      await tester.pumpAndSettle();
      expect(find.text('Warm chocolate milk'), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail_back_button')));
      await tester.pumpAndSettle();

      // Perpindahan antar-tab tidak memanggil ulang API
      expect(apiRequestCount, 2);

      // Logout dari Profile lalu login sebagai Akun B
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

      // Akun B langsung mendarat di Home (index 0) dan semua navigasi tetap bekerja
      expect(find.text('Halo, Pengguna Dua'), findsOneWidget);
      await tester.tap(find.byKey(const Key('explore_menu_button')));
      await tester.pumpAndSettle();

      final icedMenuCard = find.ancestor(
        of: find.text('Iced Coffee').last,
        matching: find.byType(BeverageCard),
      );
      await tester.tap(icedMenuCard);
      await tester.pumpAndSettle();
      expect(find.text('Chilled coffee'), findsOneWidget);

      await db.close();
      await gateway.dispose();
    },
  );

  testWidgets(
    'W2: Font kustom Poppins aktif, fallback gambar memakai logo lokal, dan GridView Menu responsif tanpa overflow',
    (WidgetTester tester) async {
      // 1. Verifikasi font kustom lokal diterapkan pada ThemeData Light & Dark
      expect(AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily, 'Poppins');
      expect(AppTheme.darkTheme.textTheme.bodyMedium?.fontFamily, 'Poppins');

      // 2. Simulasi ponsel Android sempit (320x640) dengan skala teks besar (1.4x)
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = createInMemoryDatabaseHelper();
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createSampleApiMockClient()),
      );
      final favoriteProvider = FavoriteProvider(databaseService: db);
      await favoriteProvider.syncUser('uid_w2');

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
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.4),
              ),
              child: child!,
            ),
            home: const MenuScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tidak ada overflow pada layar sempit + skala font besar
      expect(tester.takeException(), isNull);
      expect(find.byType(GridView), findsOneWidget);

      // Pastikan placeholder lokal memakai aset buna_logo.png ketika URL gambar kosong
      final logoAssetImages = tester
          .widgetList<Image>(find.byType(Image))
          .where(
            (img) =>
                img.image is AssetImage &&
                (img.image as AssetImage).assetName == AppStrings.logoAssetPath,
          );
      expect(logoAssetImages, isNotEmpty);

      // Pastikan pada layar ponsel (320dp) GridView menggunakan 2 kolom
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);

      await db.close();
    },
  );
}
