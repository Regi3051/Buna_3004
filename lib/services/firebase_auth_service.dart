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

  static const _errorMessages = {
    'invalid-email': 'Format email tidak valid.',
    'user-not-found': 'Akun dengan email ini belum terdaftar.',
    'wrong-password': 'Email atau password salah.',
    'invalid-credential': 'Email atau password salah.',
    'email-already-in-use':
        'Email sudah terdaftar. Silakan login atau gunakan email lain.',
    'weak-password': 'Password terlalu lemah. Gunakan minimal 6 karakter.',
    'user-disabled': 'Akun ini telah dinonaktifkan.',
    'too-many-requests': 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.',
    'network-request-failed':
        'Tidak dapat terhubung ke server Firebase. Periksa koneksi internet Anda.',
    'operation-not-allowed':
        'Metode login Email/Password belum diaktifkan di Firebase Console.',
  };

  @override
  Stream<UserModel?> authStateChanges() =>
      _firebaseAuth.authStateChanges().map(_mapFirebaseUser);

  @override
  UserModel? get currentUser => _mapFirebaseUser(_firebaseAuth.currentUser);

  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapFirebaseUser(cred.user);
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
      final name = fullName.trim();
      final cred = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = cred.user;
      if (fbUser == null) {
        throw const AuthException('Gagal membuat akun pengguna.');
      }
      if (name.isNotEmpty) {
        await fbUser.updateDisplayName(name);
        await fbUser.reload();
      }
      final refreshed = _firebaseAuth.currentUser ?? fbUser;
      return UserModel(
        uid: refreshed.uid,
        fullName: refreshed.displayName?.trim().isNotEmpty == true
            ? refreshed.displayName!.trim()
            : name,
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
    final name = user.displayName?.trim() ?? '';
    return UserModel(
      uid: user.uid,
      fullName: name.isNotEmpty
          ? name
          : (email.contains('@') ? email.split('@').first : 'Pengguna Buna'),
      email: email,
    );
  }

  static String mapFirebaseErrorCode(String code) =>
      _errorMessages[code] ?? 'Terjadi kesalahan autentikasi. Silakan coba lagi.';
}

/// Service autentikasi Firebase + penyimpanan profil non-sensitif di SQLite.
class FirebaseAuthService {
  FirebaseAuthService({
    this.gateway,
    LocalDatabaseService? databaseHelper,
  }) : _db = databaseHelper ?? LocalDatabaseService.instance;

  final AuthGateway? gateway;
  final LocalDatabaseService _db;

  AuthGateway get _gateway => gateway ?? FirebaseAuthGateway();
  UserModel? get currentUser => _gateway.currentUser;

  Stream<UserModel?> authStateChanges() {
    return _gateway.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      final merged = await _mergeSavedProfile(user);
      await _db.upsertUser(merged);
      return merged;
    });
  }

  Future<UserModel> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final user = await _gateway.createUserWithEmailAndPassword(
      fullName: fullName,
      email: email,
      password: password,
    );
    await _db.upsertUser(user);
    return user;
  }

  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final user = await _gateway.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final resolved = await _mergeSavedProfile(user);
    await _db.upsertUser(resolved);
    return resolved;
  }

  Future<void> logout() => _gateway.signOut();

  Future<UserModel> _mergeSavedProfile(UserModel user) async {
    final saved = await _db.getUserByUid(user.uid);
    return UserModel(
      uid: user.uid,
      fullName:
          user.fullName.isNotEmpty ? user.fullName : (saved?.fullName ?? ''),
      email: user.email.isNotEmpty ? user.email : (saved?.email ?? ''),
    );
  }
}
