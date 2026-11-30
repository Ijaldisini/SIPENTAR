import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/models/penggunaan_operasional/penggunaan_operasional_model.dart';

void main() {
  group('PenggunaanOperasionalModel.fromJson', () {
    test('mem-parsing data penggunaan beserta relasi user dan stok', () {
      final model = PenggunaanOperasionalModel.fromJson({
        'id': 17,
        'user_id': 4,
        'stok_id': 9,
        'tanggal': '2026-05-20',
        'jumlah': '2.50',
        'keterangan': 'Pemakaian nutrisi harian',
        'user': {
          'id': 4,
          'nama': 'Petugas Kebun',
          'username': 'petugas',
          'role': 'pegawai',
        },
        'stok': {
          'id': 9,
          'nama_bahan': 'Nutrisi AB Mix',
          'kategori': 'Nutrisi',
          'satuan': 'Liter',
          'jumlah_stok': '12.50',
          'batas_minimum': '3.00',
          'is_low': false,
          'created_at': '2026-05-01T08:00:00.000000Z',
          'updated_at': '2026-05-20T08:00:00.000000Z',
        },
        'created_at': '2026-05-20T09:30:00.000000Z',
        'updated_at': '2026-05-20T09:30:00.000000Z',
      });

      expect(model.id, 17);
      expect(model.userId, 4);
      expect(model.stokId, 9);
      expect(model.tanggal, DateTime(2026, 5, 20));
      expect(model.jumlah, 2.5);
      expect(model.keterangan, 'Pemakaian nutrisi harian');
      expect(model.user?.nama, 'Petugas Kebun');
      expect(model.stok?.namaBahan, 'Nutrisi AB Mix');
      expect(model.createdAt, isNotNull);
      expect(model.updatedAt, isNotNull);
    });

    test('menerima angka JSON dan ID dalam bentuk string', () {
      final model = PenggunaanOperasionalModel.fromJson({
        'id': '18',
        'user_id': '4',
        'stok_id': '9',
        'tanggal': '2026-05-21',
        'jumlah': 1.25,
      });

      expect(model.id, 18);
      expect(model.userId, 4);
      expect(model.stokId, 9);
      expect(model.jumlah, 1.25);
      expect(model.keterangan, isNull);
      expect(model.user, isNull);
      expect(model.stok, isNull);
      expect(model.createdAt, isNull);
      expect(model.updatedAt, isNull);
    });

    test('menerima keterangan null', () {
      final model = PenggunaanOperasionalModel.fromJson({
        'id': 19,
        'user_id': 4,
        'stok_id': 9,
        'tanggal': '2026-05-22',
        'jumlah': '0.75',
        'keterangan': null,
      });

      expect(model.keterangan, isNull);
    });

    test('menolak ID yang tidak valid', () {
      expect(
        () => PenggunaanOperasionalModel.fromJson({
          'id': 'bukan-id',
          'user_id': 4,
          'stok_id': 9,
          'tanggal': '2026-05-20',
          'jumlah': 1,
        }),
        throwsFormatException,
      );
    });

    test('menolak jumlah yang bukan angka finite', () {
      expect(
        () => PenggunaanOperasionalModel.fromJson({
          'id': 17,
          'user_id': 4,
          'stok_id': 9,
          'tanggal': '2026-05-20',
          'jumlah': 'NaN',
        }),
        throwsFormatException,
      );
    });

    test('menolak tanggal wajib yang tidak valid', () {
      expect(
        () => PenggunaanOperasionalModel.fromJson({
          'id': 17,
          'user_id': 4,
          'stok_id': 9,
          'tanggal': 'bukan-tanggal',
          'jumlah': 1,
        }),
        throwsFormatException,
      );
    });

    test('menolak format relasi yang bukan object', () {
      expect(
        () => PenggunaanOperasionalModel.fromJson({
          'id': 17,
          'user_id': 4,
          'stok_id': 9,
          'tanggal': '2026-05-20',
          'jumlah': 1,
          'user': 'pegawai',
        }),
        throwsFormatException,
      );
    });
  });
}
