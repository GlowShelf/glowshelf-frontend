// Bersama (Anggota 1 & 2) - validasi form login dan form produk.
class Validators {
  static String? email(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email wajib diisi';
    final RegExp regex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!regex.hasMatch(text)) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    final String text = value ?? '';
    if (text.isEmpty) return 'Password wajib diisi';
    if (text.length < 6) return 'Password minimal 6 karakter';
    return null;
  }

  static String? required(String? value, [String label = 'Field']) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return '$label wajib diisi';
    return null;
  }
}
