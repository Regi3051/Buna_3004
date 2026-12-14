/// Model data pengguna yang terhubung dengan Firebase Authentication UID.
/// Tidak pernah menyimpan password.
class UserModel {
  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
  });

  final String uid;
  final String fullName;
  final String email;

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: (map['uid'] ?? '').toString(),
      fullName: (map['full_name'] ?? map['fullName'] ?? '').toString().trim(),
      email: (map['email'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toSqliteMap() {
    return {
      'uid': uid,
      'full_name': fullName,
      'email': email,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }
}
