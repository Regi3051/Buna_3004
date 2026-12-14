import 'package:flutter/material.dart';

/// Konstanta warna utama (Light Mode & Dark Mode) untuk aplikasi Buna.
/// Mengusung palet warna cokelat dan krem yang hangat.
class AppColors {
  AppColors._();

  // Light Mode
  static const Color primary = Color(0xFF593821);
  static const Color secondary = Color(0xFFA47755);
  static const Color background = Color(0xFFF2E6D5);
  static const Color surface = Color(0xFFFFF9F0);
  static const Color accent = Color(0xFFC79563);
  static const Color text = Color(0xFF35251C);

  // Dark Mode
  static const Color darkPrimary = Color(0xFFA47755);
  static const Color darkSecondary = Color(0xFFC79563);
  static const Color darkBackground = Color(0xFF211914);
  static const Color darkSurface = Color(0xFF34261F);
  static const Color darkAccent = Color(0xFFC79563);
  static const Color darkText = Color(0xFFFFF5E8);
}
