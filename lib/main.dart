import 'package:flutter/material.dart';

import 'core/constants/app_strings.dart';
import 'core/themes/app_theme.dart';
import 'screens/home/home_screen.dart';

void main() {
  runApp(const BunaApp());
}

/// Root widget aplikasi Buna.
class BunaApp extends StatelessWidget {
  const BunaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
