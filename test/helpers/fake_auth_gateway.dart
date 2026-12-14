import 'dart:async';

import 'package:buna_3004/models/user_model.dart';
import 'package:buna_3004/services/firebase_auth_service.dart';
import 'package:buna_3004/services/local_database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Gateway palsu in-memory untuk menguji alur Firebase `authStateChanges()`
/// tanpa koneksi jaringan asli.
class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({UserModel? initialUser}) : _currentUser = initialUser;

  final _controller = StreamController<UserModel?>.broadcast();
  final Map<String, ({String uid, String fullName, String password})>
      _accounts = {};

  UserModel? _currentUser;
  int _uidCounter = 1;

  @override
  Stream<UserModel?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  UserModel? get currentUser => _currentUser;

  void seedAccount({
    required String uid,
    required String fullName,
    required String email,
    required String password,
    bool signedIn = false,
  }) {
    final normalized = email.trim().toLowerCase();
    _accounts[normalized] = (
      uid: uid,
      fullName: fullName.trim(),
      password: password,
    );
    if (signedIn) {
      _currentUser = UserModel(
        uid: uid,
        fullName: fullName.trim(),
        email: normalized,
      );
    }
  }

  @override
  Future<UserModel> createUserWithEmailAndPassword({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (_accounts.containsKey(normalized)) {
      throw AuthException(
        FirebaseAuthGateway.mapFirebaseErrorCode('email-already-in-use'),
      );
    }
    final uid = 'uid_${_uidCounter++}';
    final user = UserModel(
      uid: uid,
      fullName: fullName.trim(),
      email: normalized,
    );
    _accounts[normalized] = (
      uid: uid,
      fullName: fullName.trim(),
      password: password,
    );
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<UserModel> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final record = _accounts[normalized];
    if (record == null || record.password != password) {
      throw AuthException(
        FirebaseAuthGateway.mapFirebaseErrorCode('invalid-credential'),
      );
    }
    final user = UserModel(
      uid: record.uid,
      fullName: record.fullName,
      email: normalized,
    );
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

/// Membuat instance SQLite in-memory tanpa isolate terpisah agar kompatibel
/// dengan FakeAsync pada `testWidgets`.
LocalDatabaseService createInMemoryDatabaseHelper() {
  sqfliteFfiInit();
  return LocalDatabaseService(
    databaseFactoryOverride: databaseFactoryFfiNoIsolate,
    databasePathOverride: inMemoryDatabasePath,
  );
}
