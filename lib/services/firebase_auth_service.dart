import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'local_database_service.dart';

/// Exception untuk kesalahan proses autentikasi Firebase.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak gateway autentikasi agar [FirebaseAuthService] mudah diuji dengan fake/mock.
abstract class AuthGateway {
  Stream<UserModel?> authStateChanges();

  UserModel? get currentUser;

  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<UserModel> createUserWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> signOut();
}

/// Implementasi produksi menggunakan Firebase Authentication Email/Password.
class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  @override
  Stream<UserModel?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map(_mapFirebaseUser);
  }

  @override
  UserModel? get currentUser => _mapFirebaseUser(_firebaseAuth.currentUser);

  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapFirebaseUser(credential.user);
      if (user == null) {
        throw const AuthException('Data pengguna tidak ditemukan.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthException(mapFirebaseErrorCode(e.code));
    }
  }

  @override
  Future<UserModel> createUserWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final normalizedName = fullName.trim();
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthException('Gagal membuat akun pengguna.');
      }

      if (normalizedName.isNotEmpty) {
        await firebaseUser.updateDisplayName(normalizedName);
        await firebaseUser.reload();
      }

      final refreshed = _firebaseAuth.currentUser ?? firebaseUser;
      return UserModel(
        uid: refreshed.uid,
        fullName: (refreshed.displayName?.trim().isNotEmpty == true)
            ? refreshed.displayName!.trim()
            : normalizedName,
        email: refreshed.email ?? email.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(mapFirebaseErrorCode(e.code));
    }
  }

  @override
  Future<void> signOut() => _firebaseAuth.signOut();

  static UserModel? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final displayName = user.displayName?.trim();
    final fallbackName =
        email.contains('@') ? email.split('@').first : 'Pengguna Buna';
    return UserModel(
      uid: user.uid,
      fullName: (displayName != null && displayName.isNotEmpty)
          ? displayName
          : fallbackName,
      email: email,
    );
  }

  /// Mengubah kode galat FirebaseAuth menjadi pesan Bahasa Indonesia yang jelas.
  static String mapFirebaseErrorCode(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
        return 'Akun dengan email ini belum terdaftar.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan login atau gunakan email lain.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Tidak dapat terhubung ke server Firebase. Periksa koneksi internet Anda.';
      case 'operation-not-allowed':
        return 'Metode login Email/Password belum diaktifkan di Firebase Console.';
      default:
        return 'Terjadi kesalahan autentikasi. Silakan coba lagi.';
    }
  }
}

/// Service autentikasi berbasis Firebase Authentication dan penyimpanan
/// profil non-sensitif (UID, nama, email) di SQLite.
class FirebaseAuthService {
  FirebaseAuthService({
    this.gateway,
    LocalDatabaseService? databaseHelper,
  }) : _databaseHelper = databaseHelper ?? LocalDatabaseService.instance;

  final AuthGateway? gateway;
  final LocalDatabaseService _databaseHelper;

  AuthGateway get _resolvedGateway => gateway ?? FirebaseAuthGateway();

  Stream<UserModel?> authStateChanges() {
    return _resolvedGateway.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      final saved = await _databaseHelper.getUserByUid(user.uid);
      final merged = UserModel(
        uid: user.uid,
        fullName: user.fullName.isNotEmpty
            ? user.fullName
            : (saved?.fullName ?? ''),
        email: user.email.isNotEmpty ? user.email : (saved?.email ?? ''),
      );
      await _databaseHelper.upsertUser(merged);
      return merged;
    });
  }

  UserModel? get currentUser => _resolvedGateway.currentUser;

  Future<UserModel> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final user = await _resolvedGateway.createUserWithEmailAndPassword(
      fullName: fullName,
      email: email,
      password: password,
    );
    await _databaseHelper.upsertUser(user);
    return user;
  }

  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final user = await _resolvedGateway.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final saved = await _databaseHelper.getUserByUid(user.uid);
    final resolved = UserModel(
      uid: user.uid,
      fullName: user.fullName.isNotEmpty
          ? user.fullName
          : (saved?.fullName ?? ''),
      email: user.email,
    );
    await _databaseHelper.upsertUser(resolved);
    return resolved;
  }

  Future<void> logout() => _resolvedGateway.signOut();
}
