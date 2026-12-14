import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/firebase_auth_service.dart';

/// Provider autentikasi yang mengandalkan `authStateChanges()` dari Firebase
/// sebagai sumber status login utama tanpa boolean lokal pengganti sesi.
class AuthProvider extends ChangeNotifier {
  AuthProvider({FirebaseAuthService? authService})
      : _authService = authService ?? FirebaseAuthService();

  final FirebaseAuthService _authService;

  Stream<UserModel?>? _broadcastAuthStream;
  StreamSubscription<UserModel?>? _syncSubscription;

  UserModel? _streamUser;
  bool _isLoading = false;
  String? _errorMessage;

  /// Mengambil user aktif langsung dari FirebaseAuth.currentUser (atau hasil stream).
  UserModel? get currentUser => _authService.currentUser ?? _streamUser;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Stream `authStateChanges()` tunggal yang stabil untuk `StreamBuilder`.
  Stream<UserModel?> authStateChanges() {
    if (_broadcastAuthStream == null) {
      _broadcastAuthStream =
          _authService.authStateChanges().asBroadcastStream();
      _syncSubscription = _broadcastAuthStream!.listen((user) {
        _streamUser = user;
        notifyListeners();
      });
    }
    return _broadcastAuthStream!;
  }

  /// Mendaftarkan akun baru melalui Firebase Authentication Email/Password.
  Future<bool> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.registerWithEmail(
        fullName: fullName,
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal mendaftarkan akun. Silakan coba lagi.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Melakukan login menggunakan Firebase Authentication Email/Password.
  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.loginWithEmail(
        email: email,
        password: password,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat login. Silakan coba lagi.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Keluar dari sesi Firebase tanpa menghapus Favorite di SQLite atau tema.
  Future<void> logout() => _authService.logout();

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    super.dispose();
  }
}
