import '../auth/user_model.dart';
import '../stok/stok_model.dart';

/// Representasi satu catatan penggunaan stok operasional.
///
/// Relasi [user] dan [stok] mengikuti resource backend dan dibuat nullable
/// agar model tetap dapat membaca respons yang tidak menyertakan relasi.
class PenggunaanOperasionalModel {
  final int id;
  final int userId;
  final int stokId;
  final DateTime tanggal;
  final double jumlah;
  final String? keterangan;
  final UserModel? user;
  final StokModel? stok;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PenggunaanOperasionalModel({
    required this.id,
    required this.userId,
    required this.stokId,
    required this.tanggal,
    required this.jumlah,
    this.keterangan,
    this.user,
    this.stok,
    this.createdAt,
    this.updatedAt,
  });

  factory PenggunaanOperasionalModel.fromJson(Map<String, dynamic> json) {
    final userJson = _parseNestedJson(json['user'], 'user');
    final stokJson = _parseNestedJson(json['stok'], 'stok');

    return PenggunaanOperasionalModel(
      id: _parseInt(json['id'], 'id'),
      userId: _parseInt(json['user_id'], 'user_id'),
      stokId: _parseInt(json['stok_id'], 'stok_id'),
      tanggal: _parseRequiredDate(json['tanggal'], 'tanggal'),
      jumlah: _parseDouble(json['jumlah'], 'jumlah'),
      keterangan: _parseNullableString(json['keterangan'], 'keterangan'),
      user: userJson == null ? null : UserModel.fromJson(userJson),
      stok: stokJson == null ? null : StokModel.fromJson(stokJson),
      createdAt: _parseNullableDate(json['created_at'], 'created_at'),
      updatedAt: _parseNullableDate(json['updated_at'], 'updated_at'),
    );
  }

  static int _parseInt(dynamic value, String field) {
    if (value is int) return value;
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Format $field penggunaan operasional tidak valid.');
  }

  static double _parseDouble(dynamic value, String field) {
    if (value is num) {
      final parsed = value.toDouble();
      if (parsed.isFinite) return parsed;
    } else if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null && parsed.isFinite) return parsed;
    }
    throw FormatException('Format $field penggunaan operasional tidak valid.');
  }

  static String? _parseNullableString(dynamic value, String field) {
    if (value == null) return null;
    if (value is String) return value;
    throw FormatException('Format $field penggunaan operasional tidak valid.');
  }

  static DateTime _parseRequiredDate(dynamic value, String field) {
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Format $field penggunaan operasional tidak valid.');
  }

  static DateTime? _parseNullableDate(dynamic value, String field) {
    if (value == null || value == '') return null;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Format $field penggunaan operasional tidak valid.');
  }

  static Map<String, dynamic>? _parseNestedJson(dynamic value, String field) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw FormatException(
      'Format relasi $field penggunaan operasional tidak valid.',
    );
  }
}
