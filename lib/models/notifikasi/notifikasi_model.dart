/// Model untuk satu notifikasi stok rendah dari endpoint GET /notifikasi.
///
/// Endpoint hanya mengembalikan stok dengan jumlah_stok <= batas_minimum.
/// Tidak ada operasi create, update, delete, maupun status sudah dibaca pada
/// kontrak endpoint notifikasi saat ini.
class NotifikasiModel {
  final int id;
  final String namaBahan;
  final String kategori;
  final double jumlahStok;
  final double batasMinimum;
  final String message;

  const NotifikasiModel({
    required this.id,
    required this.namaBahan,
    required this.kategori,
    required this.jumlahStok,
    required this.batasMinimum,
    required this.message,
  });

  /// Membaca satu item dari properti `data` pada response GET /notifikasi.
  factory NotifikasiModel.fromJson(Map<String, dynamic> json) {
    final id = _readInt(json['id']);
    final namaBahan = _readString(json['nama_bahan'], 'nama_bahan');
    final kategori = _readString(json['kategori'], 'kategori');
    final jumlahStok = _readDouble(json['jumlah_stok'], 'jumlah_stok');
    final batasMinimum = _readDouble(json['batas_minimum'], 'batas_minimum');
    final message = _readString(json['message'], 'message');

    if (id == null || id < 1) {
      throw const FormatException('ID notifikasi stok tidak valid.');
    }

    return NotifikasiModel(
      id: id,
      namaBahan: namaBahan,
      kategori: kategori,
      jumlahStok: jumlahStok,
      batasMinimum: batasMinimum,
      message: message,
    );
  }

  /// Bernilai true ketika jumlah stok sama dengan atau di bawah batas minimum.
  /// Rumus ini mengikuti filter pada NotifikasiController backend.
  bool get isLow => jumlahStok <= batasMinimum;

  static int? _readInt(dynamic value) {
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.truncateToDouble()) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '');
  }

  static double _readDouble(dynamic value, String field) {
    final parsed = value is num
        ? value.toDouble()
        : value is String
        ? double.tryParse(value.trim())
        : null;

    if (parsed == null || !parsed.isFinite) {
      throw FormatException('Format $field pada notifikasi tidak valid.');
    }

    return parsed;
  }

  static String _readString(dynamic value, String field) {
    if (value is String) return value;
    throw FormatException('Format $field pada notifikasi tidak valid.');
  }
}
