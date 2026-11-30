/// Aturan akses berbasis role yang dipakai oleh antarmuka SIPENTAR.
///
/// Otorisasi sebenarnya tetap wajib diterapkan oleh backend. Helper ini hanya
/// menentukan fitur yang boleh ditampilkan pada aplikasi Flutter.
class RoleAccess {
  const RoleAccess._();

  /// Data dan fitur keuangan hanya boleh ditampilkan kepada Pemilik.
  static bool canViewFinance(String? role) {
    return role?.trim().toLowerCase() == 'pemilik';
  }
}
