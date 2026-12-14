import 'dart:convert';

import 'package:buna_3004/core/constants/app_strings.dart';
import 'package:buna_3004/main.dart';
import 'package:buna_3004/providers/coffee_provider.dart';
import 'package:buna_3004/providers/favorite_provider.dart';
import 'package:buna_3004/screens/auth/login_screen.dart';
import 'package:buna_3004/screens/home/home_screen.dart';
import 'package:buna_3004/screens/profile/profile_screen.dart';
import 'package:buna_3004/services/auth_service.dart';
import 'package:buna_3004/services/coffee_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    SharedPreferences.setMockInitialValues({
      'buna_theme_mode': 'dark',
    });
  });

  testWidgets(
    'Profile menampilkan avatar, nama, email, info Buna, versi, dan tanpa edit profil',
    (WidgetTester tester) async {
      final authService = AuthService();
      await authService.register(
        fullName: 'Dewi Lestari',
        email: 'dewi@buna.app',
        password: 'password123',
      );
      await authService.login(
        email: 'dewi@buna.app',
        password: 'password123',
      );

      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createProfileTestMockClient()),
      );

      await tester.pumpWidget(BunaApp(coffeeProvider: coffeeProvider));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byKey(const Key('profile_avatar')), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('Dewi Lestari'), findsOneWidget);
      expect(find.text('dewi@buna.app'), findsOneWidget);
      expect(find.text(AppStrings.appName), findsOneWidget);
      expect(find.text('Versi Aplikasi'), findsOneWidget);
      expect(find.text('v${AppStrings.appVersion}'), findsOneWidget);
      expect(find.byKey(const Key('logout_button')), findsOneWidget);

      // Pastikan tidak ada fitur edit profil
      expect(find.textContaining('Edit'), findsNothing);
    },
  );

  testWidgets(
    'Skenario Logout: Cancel tetap di Profile; Logout mengarahkan ke Login, blokir Back ke Home, dan pertahankan Favorite/akun/tema',
    (WidgetTester tester) async {
      final authService = AuthService();
      await authService.register(
        fullName: 'Dewi Lestari',
        email: 'dewi@buna.app',
        password: 'password123',
      );
      await authService.login(
        email: 'dewi@buna.app',
        password: 'password123',
      );

      final favoriteProvider = FavoriteProvider();
      await favoriteProvider.toggleFavorite('hot_1');

      final coffeeProvider = CoffeeProvider(
        apiService: CoffeeApiService(client: _createProfileTestMockClient()),
      );

      await tester.pumpWidget(
        BunaApp(
          coffeeProvider: coffeeProvider,
          favoriteProvider: favoriteProvider,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      // 1. Tekan Logout -> dialog muncul -> pilih Cancel -> tetap di Profile
      await tester.ensureVisible(find.byKey(const Key('logout_button')));
      await tester.tap(find.byKey(const Key('logout_button')));
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Logout'), findsOneWidget);
      expect(find.byKey(const Key('logout_cancel_button')), findsOneWidget);
      expect(find.byKey(const Key('logout_confirm_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('logout_cancel_button')));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Dewi Lestari'), findsOneWidget);

      // 2. Tekan Logout -> pilih Logout -> diarahkan ke LoginScreen
      await tester.tap(find.byKey(const Key('logout_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout_confirm_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // 3. Tombol Back Android pada LoginScreen tidak bisa kembali ke Home
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // 4. Data Favorite, akun lokal, dan preferensi tema tetap tersimpan
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('buna_theme_mode'), 'dark');
      expect(prefs.getStringList('buna_favorite_unique_ids'), ['hot_1']);
      expect(prefs.getString('buna_registered_users'), isNotEmpty);

      // 5. Login kembali dengan akun yang sama -> data tetap ada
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
    },
  );
}
