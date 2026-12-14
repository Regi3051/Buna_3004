import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_strings.dart';
import 'core/themes/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/coffee_provider.dart';
import 'providers/favorite_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_navigation_screen.dart';

void main() {
  runApp(const BunaApp());
}

/// Root widget aplikasi Buna.
class BunaApp extends StatelessWidget {
  const BunaApp({
    super.key,
    this.authProvider,
    this.coffeeProvider,
    this.favoriteProvider,
  });

  final AuthProvider? authProvider;
  final CoffeeProvider? coffeeProvider;
  final FavoriteProvider? favoriteProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => (authProvider ?? AuthProvider())..checkSession(),
        ),
        ChangeNotifierProvider<CoffeeProvider>(
          create: (_) => coffeeProvider ?? CoffeeProvider(),
        ),
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => (favoriteProvider ?? FavoriteProvider())..loadFavorites(),
        ),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _AuthGate(),
      ),
    );
  }
}

/// Menentukan halaman awal berdasarkan status sesi login pengguna.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final authStatus = context.select<AuthProvider, AuthStatus>(
      (provider) => provider.status,
    );

    switch (authStatus) {
      case AuthStatus.checking:
        return const Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        );
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.authenticated:
        return const MainNavigationScreen();
    }
  }
}
