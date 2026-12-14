import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';

/// Exception untuk kesalahan pada proses autentikasi lokal.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Service autentikasi lokal berbasis SharedPreferences dan salted SHA-256.
///
/// Catatan: Mekanisme penyimpanan lokal ini dibuat khusus untuk prototipe
/// pembelajaran dan tidak dimaksudkan sebagai sistem keamanan produksi.
class AuthService {
  AuthService({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String _usersStorageKey = 'buna_registered_users';
  static const String _sessionEmailKey = 'buna_active_session_email';

  final Future<SharedPreferences> Function() _prefsProvider;

  /// Mendaftarkan akun baru secara lokal dengan password yang di-hash + salt.
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();

    final prefs = await _prefsProvider();
    final users = _readUsersMap(prefs);

    if (users.containsKey(normalizedEmail)) {
      throw const AuthException(
        'Email sudah terdaftar. Silakan login atau gunakan email lain.',
      );
    }

    final salt = _generateSalt();
    final passwordHash = _hashPassword(password: password, salt: salt);

    users[normalizedEmail] = {
      'fullName': normalizedName,
      'email': normalizedEmail,
      'salt': salt,
      'passwordHash': passwordHash,
    };

    await prefs.setString(_usersStorageKey, jsonEncode(users));
    return UserModel(fullName: normalizedName, email: normalizedEmail);
  }

  /// Memverifikasi kredensial pengguna dan menyimpan sesi login lokal.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final prefs = await _prefsProvider();
    final users = _readUsersMap(prefs);

    final record = users[normalizedEmail];
    if (record is! Map<String, dynamic>) {
      throw const AuthException('Email atau password salah.');
    }

    final salt = (record['salt'] ?? '').toString();
    final storedHash = (record['passwordHash'] ?? '').toString();
    final inputHash = _hashPassword(password: password, salt: salt);

    if (salt.isEmpty || inputHash != storedHash) {
      throw const AuthException('Email atau password salah.');
    }

    await prefs.setString(_sessionEmailKey, normalizedEmail);
    return UserModel.fromJson(record);
  }

  /// Mengambil pengguna yang sedang login dari sesi lokal, jika ada.
  Future<UserModel?> getCurrentUser() async {
    final prefs = await _prefsProvider();
    final activeEmail = prefs.getString(_sessionEmailKey);
    if (activeEmail == null || activeEmail.isEmpty) {
      return null;
    }

    final users = _readUsersMap(prefs);
    final record = users[activeEmail];
    if (record is! Map<String, dynamic>) {
      await prefs.remove(_sessionEmailKey);
      return null;
    }

    return UserModel.fromJson(record);
  }

  /// Menghapus sesi login aktif tanpa menghapus data akun terdaftar.
  Future<void> logout() async {
    final prefs = await _prefsProvider();
    await prefs.remove(_sessionEmailKey);
  }

  Map<String, dynamic> _readUsersMap(SharedPreferences prefs) {
    final raw = prefs.getString(_usersStorageKey);
    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Abaikan data korup dan kembalikan map kosong.
    }
    return <String, dynamic>{};
  }

  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  String _hashPassword({
    required String password,
    required String salt,
  }) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }
}
