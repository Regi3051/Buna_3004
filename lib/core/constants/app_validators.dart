/// Kumpulan fungsi validasi input form autentikasi Buna.
class AppValidators {
  AppValidators._();

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? validateFullName(String? value) =>
      (value == null || value.trim().isEmpty)
          ? 'Nama lengkap tidak boleh kosong.'
          : null;

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email tidak boleh kosong.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Format email tidak valid.';
    return null;
  }

  static String? validateLoginPassword(String? value) =>
      (value == null || value.isEmpty) ? 'Password tidak boleh kosong.' : null;

  static String? validatePassword(String? value, {int minLength = 6}) {
    final emptyError = validateLoginPassword(value);
    if (emptyError != null) return emptyError;
    return value!.length < minLength
        ? 'Password minimal $minLength karakter.'
        : null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi password tidak boleh kosong.';
    }
    return value != password
        ? 'Password dan konfirmasi password tidak sama.'
        : null;
  }
}
