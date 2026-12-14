import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_strings.dart';
import 'core/themes/app_theme.dart';
import 'providers/coffee_provider.dart';
import 'screens/home/home_screen.dart';

void main() {
  runApp(const BunaApp());
}

/// Root widget aplikasi Buna.
class BunaApp extends StatelessWidget {
  const BunaApp({super.key, this.coffeeProvider});

  final CoffeeProvider? coffeeProvider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CoffeeProvider>(
      create: (_) => coffeeProvider ?? CoffeeProvider(),
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const HomeScreen(),
      ),
    );
  }
}
