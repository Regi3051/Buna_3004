import 'dart:convert';

import 'package:buna_3004/core/constants/app_colors.dart';
import 'package:buna_3004/core/constants/app_strings.dart';
import 'package:buna_3004/core/themes/app_theme.dart';
import 'package:buna_3004/main.dart';
import 'package:buna_3004/providers/auth_provider.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/providers/theme_provider.dart';
import 'package:buna_3004/screens/auth/login_screen.dart';
import 'package:buna_3004/screens/home/home_screen.dart';
import 'package:buna_3004/screens/profile/profile_screen.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:buna_3004/services/firebase_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_gateway.dart';

MockClient _createProfileTestMockClient() {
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

  testWidgets(
    'Profile menampilkan data pengguna, Dark Mode toggle tersimpan di SharedPreferences, info Buna, dan tanpa edit profil',
    (WidgetTester tester) async {
      final db = createInMemoryDatabaseHelper();
      final gateway = FakeAuthGateway()
        ..seedAccount(
          uid: 'uid_dewi',
          fullName: 'Dewi Lestari',
          email: 'dewi@buna.app',
          password: 'password123',
          signedIn: true,
        );
      final authProvider = AuthProvider(
        authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
      );
      final favoriteProvider = FavoriteProvider(databaseHelper: db);
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createProfileTestMockClient()),
      );

      await tester.pumpWidget(
        BunaApp(
          authProvider: authProvider,
          coffeeProvider: coffeeProvider,
          favoriteProvider: favoriteProvider,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byKey(const Key('profile_avatar')), findsOneWidget);
      expect(find.text('Dewi Lestari'), findsOneWidget);
      expect(find.text('dewi@buna.app'), findsOneWidget);
      expect(find.text(AppStrings.appName), findsOneWidget);
      expect(find.text('v${AppStrings.appVersion}'), findsOneWidget);
      expect(find.textContaining('Edit'), findsNothing);

      // Uji toggle Dark Mode tersimpan di SharedPreferences pada key `is_dark_mode`
      expect(find.text('Tema Terang Aktif'), findsOneWidget);
      await tester.tap(find.byKey(const Key('theme_mode_switch')));
      await tester.pumpAndSettle();
      expect(find.text('Tema Gelap Aktif'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(ThemeProvider.storageKey, 'is_dark_mode');
      expect(prefs.getBool('is_dark_mode'), isTrue);

      // Pastikan seluruh MaterialApp langsung memakai warna Dark Mode yang ditentukan
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(AppTheme.lightTheme.colorScheme.primary, AppColors.primary);
      expect(AppTheme.lightTheme.scaffoldBackgroundColor, AppColors.background);
      expect(AppTheme.lightTheme.colorScheme.surface, AppColors.surface);
      expect(AppTheme.darkTheme.colorScheme.primary, AppColors.darkPrimary);
      expect(AppTheme.darkTheme.colorScheme.secondary, AppColors.darkSecondary);
      expect(
        AppTheme.darkTheme.scaffoldBackgroundColor,
        AppColors.darkBackground,
      );
      expect(AppTheme.darkTheme.colorScheme.surface, AppColors.darkSurface);
      expect(AppTheme.darkTheme.colorScheme.onSurface, AppColors.darkText);

      // Simulasi buka ulang aplikasi -> ThemeProvider membaca `is_dark_mode`
      final reopenedThemeProvider = ThemeProvider();
      await reopenedThemeProvider.loadTheme();
      expect(reopenedThemeProvider.isDarkMode, isTrue);
      expect(reopenedThemeProvider.themeMode, ThemeMode.dark);

      await db.close();
      await gateway.dispose();
    },
  );

  testWidgets(
    'Skenario Logout: Cancel tetap di Profile; Logout mengarahkan ke Login, blokir Back ke Home, dan pertahankan Favorite SQLite & tema',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        ThemeProvider.storageKey: true,
      });

      final db = createInMemoryDatabaseHelper();
      final gateway = FakeAuthGateway()
        ..seedAccount(
          uid: 'uid_dewi',
          fullName: 'Dewi Lestari',
          email: 'dewi@buna.app',
          password: 'password123',
          signedIn: true,
        );
      final authProvider = AuthProvider(
        authService: FirebaseAuthService(gateway: gateway, databaseHelper: db),
      );
      final favoriteProvider = FavoriteProvider(databaseHelper: db);
      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createProfileTestMockClient()),
      );

      await tester.pumpWidget(
        BunaApp(
          authProvider: authProvider,
          coffeeProvider: coffeeProvider,
          favoriteProvider: favoriteProvider,
        ),
      );
      await tester.pumpAndSettle();

      await favoriteProvider.toggleFavorite('hot_1');

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      // 1. Cancel tetap di Profile
      await tester.ensureVisible(find.byKey(const Key('logout_button')));
      await tester.tap(find.byKey(const Key('logout_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('logout_cancel_button')));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);

      // 2. Logout mengarahkan ke LoginScreen
      await tester.tap(find.byKey(const Key('logout_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout_confirm_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // 3. Tombol Back Android tidak bisa kembali ke Home
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // 4. Data Favorite di SQLite dan tema di SharedPreferences tetap utuh
      expect(await db.getFavoriteIds('uid_dewi'), ['hot_1']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('is_dark_mode'), isTrue);
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );

      // 5. Login kembali -> Favorite dan tema tetap tersedia
      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        'dewi@buna.app',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'password123',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Halo, Dewi Lestari'), findsOneWidget);
      await tester.tap(find.text('Favorite'));
      await tester.pumpAndSettle();
      expect(find.text('Black Coffee'), findsWidgets);

      await db.close();
      await gateway.dispose();
    },
  );
}
