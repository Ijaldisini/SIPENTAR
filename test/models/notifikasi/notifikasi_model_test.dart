import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/models/notifikasi/notifikasi_model.dart';

void main() {
  group('NotifikasiModel', () {
    final responseJson = <String, dynamic>{
      'id': 1,
      'nama_bahan': 'Nutrisi A',
      'kategori': 'nutrisi',
      'jumlah_stok': '5.00',
      'batas_minimum': '10.00',
      'message': 'Stok Nutrisi A rendah. Sisa: 5.00 liter.',
    };

    test('membaca item notifikasi sesuai response backend', () {
      final model = NotifikasiModel.fromJson(responseJson);

      expect(model.id, 1);
      expect(model.namaBahan, 'Nutrisi A');
      expect(model.kategori, 'nutrisi');
      expect(model.jumlahStok, 5.0);
      expect(model.batasMinimum, 10.0);
      expect(model.message, 'Stok Nutrisi A rendah. Sisa: 5.00 liter.');
      expect(model.isLow, isTrue);
    });

    test('menerima nilai stok dalam bentuk angka JSON', () {
      final json = Map<String, dynamic>.from(responseJson)
        ..['jumlah_stok'] = 7.5
        ..['batas_minimum'] = 7.5;

      final model = NotifikasiModel.fromJson(json);

      expect(model.jumlahStok, 7.5);
      expect(model.batasMinimum, 7.5);
      expect(model.isLow, isTrue);
    });

    test('isLow false ketika jumlah stok di atas batas minimum', () {
      final json = Map<String, dynamic>.from(responseJson)
        ..['jumlah_stok'] = '10.01'
        ..['batas_minimum'] = '10.00';

      final model = NotifikasiModel.fromJson(json);

      expect(model.isLow, isFalse);
    });

    test('menolak response tanpa ID atau field wajib', () {
      expect(
        () => NotifikasiModel.fromJson(<String, dynamic>{
          'nama_bahan': 'Nutrisi A',
          'kategori': 'nutrisi',
          'jumlah_stok': '5.00',
          'batas_minimum': '10.00',
          'message': 'Stok rendah.',
        }),
        throwsFormatException,
      );

      final missingMessage = Map<String, dynamic>.from(responseJson)
        ..remove('message');
      expect(
        () => NotifikasiModel.fromJson(missingMessage),
        throwsFormatException,
      );
    });

    test('menolak nilai stok yang tidak valid', () {
      final invalidNumber = Map<String, dynamic>.from(responseJson)
        ..['jumlah_stok'] = 'lima';

      expect(
        () => NotifikasiModel.fromJson(invalidNumber),
        throwsFormatException,
      );
    });

    test('menolak ID tidak valid', () {
      final invalidId = Map<String, dynamic>.from(responseJson)..['id'] = 0;

      expect(() => NotifikasiModel.fromJson(invalidId), throwsFormatException);
    });
  });
}
