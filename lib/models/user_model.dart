/// Model data pengguna lokal pada aplikasi Buna.
/// Tidak menyimpan password dalam bentuk teks biasa.
class UserModel {
  const UserModel({
    required this.fullName,
    required this.email,
  });

  final String fullName;
  final String email;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      fullName: (json['fullName'] ?? '').toString().trim(),
      email: (json['email'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'email': email,
    };
  }
}
