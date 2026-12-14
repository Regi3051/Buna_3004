import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/firebase_auth_service.dart';

/// Provider autentikasi berbasis stream `authStateChanges()` Firebase.
class AuthProvider extends ChangeNotifier {
  AuthProvider({FirebaseAuthService? authService})
      : _authService = authService ?? FirebaseAuthService();

  final FirebaseAuthService _authService;

  Stream<UserModel?>? _broadcastAuthStream;
  StreamSubscription<UserModel?>? _syncSubscription;
  UserModel? _streamUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _authService.currentUser ?? _streamUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<UserModel?> authStateChanges() {
    if (_broadcastAuthStream == null) {
      _broadcastAuthStream = _authService.authStateChanges().asBroadcastStream();
      _syncSubscription = _broadcastAuthStream!.listen((user) {
        _streamUser = user;
        notifyListeners();
      });
    }
    return _broadcastAuthStream!;
  }

  Future<bool> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) =>
      _runAuthAction(
        () => _authService.registerWithEmail(
          fullName: fullName,
          email: email,
          password: password,
        ),
        fallbackError: 'Gagal mendaftarkan akun. Silakan coba lagi.',
      );

  Future<bool> loginWithEmail({
    required String email,
    required String password,
  }) =>
      _runAuthAction(
        () => _authService.loginWithEmail(email: email, password: password),
        fallbackError: 'Terjadi kesalahan saat login. Silakan coba lagi.',
      );

  Future<bool> _runAuthAction(
    Future<Object?> Function() action, {
    required String fallbackError,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    var success = false;
    try {
      await action();
      success = true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = fallbackError;
    }

    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> logout() => _authService.logout();

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    super.dispose();
  }
}
