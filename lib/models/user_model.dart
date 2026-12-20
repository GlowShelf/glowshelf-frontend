// Anggota 1 - model user hasil login / GET /auth/me.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.npm,
    required this.email,
  });

  final int id;
  final String name;
  final String npm;
  final String email;

  // Mengubah JSON dari backend menjadi UserModel.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      npm: json['npm']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  // Mengubah UserModel menjadi JSON untuk penyimpanan lokal.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'npm': npm,
      'email': email,
    };
  }

  // Mengantisipasi ID yang dikirim sebagai int atau String.
  static int _asInt(Object? value) {
    if (value is int) return value;

    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}