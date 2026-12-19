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

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: _asInt(json['id']),
      name: json['name']?.toString() ?? '',
      npm: json['npm']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'npm': npm,
        'email': email,
      };

  static int _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
