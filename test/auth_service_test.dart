import 'package:buna_3004/core/constants/app_validators.dart';
import 'package:buna_3004/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  group('AuthService lokal', () {
    test('registrasi menyimpan hash + salt tanpa password teks biasa', () async {
      final service = AuthService();
      const plainPassword = 'kopiHitam99';

      final user = await service.register(
        fullName: 'Rani Putri',
        email: 'rani@buna.app',
        password: plainPassword,
      );

      expect(user.fullName, 'Rani Putri');
      expect(user.email, 'rani@buna.app');

      final prefs = await SharedPreferences.getInstance();
      final rawUsers = prefs.getString('buna_registered_users') ?? '';
      expect(rawUsers, isNotEmpty);
      expect(rawUsers.contains(plainPassword), isFalse);
      expect(rawUsers.contains('passwordHash'), isTrue);
      expect(rawUsers.contains('salt'), isTrue);
    });

    test('registrasi email yang sama melempar AuthException', () async {
      final service = AuthService();
      await service.register(
        fullName: 'Rani Putri',
        email: 'rani@buna.app',
        password: 'password123',
      );

      expect(
        () => service.register(
          fullName: 'Rani Lain',
          email: 'RANI@buna.app',
          password: 'password456',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('login akun benar menyimpan sesi dan logout menghapus sesi', () async {
      final service = AuthService();
      await service.register(
        fullName: 'Andi Wijaya',
        email: 'andi@buna.app',
        password: 'password123',
      );

      expect(await service.getCurrentUser(), isNull);

      final loggedInUser = await service.login(
        email: 'andi@buna.app',
        password: 'password123',
      );
      expect(loggedInUser.fullName, 'Andi Wijaya');
      expect((await service.getCurrentUser())?.email, 'andi@buna.app');

      await service.logout();
      expect(await service.getCurrentUser(), isNull);

      // Pastikan akun tetap tersimpan di penyimpanan lokal saat membuat instance baru
      final newServiceInstance = AuthService();
      final reloginUser = await newServiceInstance.login(
        email: 'andi@buna.app',
        password: 'password123',
      );
      expect(reloginUser.email, 'andi@buna.app');
      expect(reloginUser.fullName, 'Andi Wijaya');
    });

    test('login akun salah melempar AuthException', () async {
      final service = AuthService();
      await service.register(
        fullName: 'Andi Wijaya',
        email: 'andi@buna.app',
        password: 'password123',
      );

      expect(
        () => service.login(
          email: 'andi@buna.app',
          password: 'passwordSalah',
        ),
        throwsA(isA<AuthException>()),
      );

      expect(
        () => service.login(
          email: 'tidakada@buna.app',
          password: 'password123',
        ),
        throwsA(isA<AuthException>()),
      );
    });
  });
}
