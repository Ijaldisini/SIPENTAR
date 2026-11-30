class UserModel {
  final int id;
  final String nama;
  final String username;
  final String role;
  final bool isActive;

  const UserModel({
    required this.id,
    required this.nama,
    required this.username,
    required this.role,
    this.isActive = true,
  });

  /// Mengubah JSON pengguna menjadi UserModel.
  ///
  /// Backend mengirim `is_active` sebagai boolean. Jika field belum tersedia
  /// pada response lama, status default `true` dipakai agar pemanggilan model
  /// yang sudah ada tetap kompatibel. Jika field hadir dengan tipe selain
  /// boolean, parsing ditolak agar status akun tidak ditafsirkan secara keliru.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    if (id == null) {
      throw const FormatException('ID pengguna tidak valid.');
    }

    final nama = json['nama'];
    final username = json['username'];
    final role = json['role'];

    if (nama is! String || username is! String || role is! String) {
      throw const FormatException('Format data pengguna tidak valid.');
    }

    var isActive = true;
    if (json.containsKey('is_active')) {
      final rawIsActive = json['is_active'];
      if (rawIsActive is! bool) {
        throw const FormatException('Status aktif pengguna tidak valid.');
      }
      isActive = rawIsActive;
    }

    return UserModel(
      id: id,
      nama: nama,
      username: username,
      role: role,
      isActive: isActive,
    );
  }
}
