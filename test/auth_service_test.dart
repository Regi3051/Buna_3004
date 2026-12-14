import 'package:buna_3004/core/constants/app_validators.dart';
import 'package:buna_3004/services/firebase_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_auth_gateway.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppValidators', () {
    test('memvalidasi nama, email, password, dan konfirmasi password', () {
      expect(AppValidators.validateFullName(''), isNotNull);
      expect(AppValidators.validateFullName('Budi Santoso'), isNull);

      expect(AppValidators.validateEmail(''), isNotNull);
      expect(AppValidators.validateEmail('bukan-email'), isNotNull);
      expect(AppValidators.validateEmail('budi@buna.app'), isNull);

      expect(AppValidators.validateLoginPassword(''), isNotNull);
      expect(AppValidators.validateLoginPassword('abc'), isNull);

      expect(AppValidators.validatePassword('12345'), isNotNull);
      expect(AppValidators.validatePassword('rahasia123'), isNull);

      expect(
        AppValidators.validateConfirmPassword('beda123', 'rahasia123'),
        isNotNull,
      );
      expect(
        AppValidators.validateConfirmPassword('rahasia123', 'rahasia123'),
        isNull,
      );
    });
  });

  group('FirebaseAuthService & error mapping', () {
    test('memetakan seluruh kode galat FirebaseAuth ke pesan Bahasa Indonesia', () {
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('email-already-in-use'),
        contains('sudah terdaftar'),
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('invalid-email'),
        'Format email tidak valid.',
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('weak-password'),
        contains('minimal 6 karakter'),
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('user-not-found'),
        contains('belum terdaftar'),
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('wrong-password'),
        'Email atau password salah.',
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('invalid-credential'),
        'Email atau password salah.',
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('too-many-requests'),
        contains('Terlalu banyak percobaan'),
      );
      expect(
        FirebaseAuthGateway.mapFirebaseErrorCode('network-request-failed'),
        contains('koneksi'),
      );
    });

    test('registerWithEmail menyimpan profil user ke SQLite tanpa password dan tidak menyimpan password di SharedPreferences', () async {
      final gateway = FakeAuthGateway();
      final db = createInMemoryDatabaseHelper();
      final service = FirebaseAuthService(gateway: gateway, databaseHelper: db);

      final user = await service.registerWithEmail(
        fullName: 'Rani Putri',
        email: 'rani@buna.app',
        password: 'password123',
      );

      expect(user.uid, isNotEmpty);
      expect(user.fullName, 'Rani Putri');
      expect(user.email, 'rani@buna.app');

      // Profil tersimpan di SQLite (tanpa kolom password)
      final sqliteUser = await db.getUserByUid(user.uid);
      expect(sqliteUser?.fullName, 'Rani Putri');
      expect(sqliteUser?.email, 'rani@buna.app');

      // SharedPreferences tidak menyimpan akun atau password
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);

      await db.close();
      await gateway.dispose();
    });

    test('authStateChanges, loginWithEmail benar, loginWithEmail salah, dan logout berjalan konsisten', () async {
      final gateway = FakeAuthGateway();
      final db = createInMemoryDatabaseHelper();
      final service = FirebaseAuthService(gateway: gateway, databaseHelper: db);

      await service.registerWithEmail(
        fullName: 'Andi Wijaya',
        email: 'andi@buna.app',
        password: 'password123',
      );
      await service.logout();

      expect(
        () => service.loginWithEmail(
          email: 'andi@buna.app',
          password: 'salah',
        ),
        throwsA(isA<AuthException>()),
      );

      final states = <String?>[];
      final sub = service.authStateChanges().listen((u) => states.add(u?.uid));
      await Future<void>.delayed(Duration.zero);

      final loggedIn = await service.loginWithEmail(
        email: 'andi@buna.app',
        password: 'password123',
      );
      await Future<void>.delayed(Duration.zero);
      await service.logout();
      await Future<void>.delayed(Duration.zero);

      expect(states, containsAllInOrder([null, loggedIn.uid, null]));

      await sub.cancel();
      await db.close();
      await gateway.dispose();
    });
  });
}
