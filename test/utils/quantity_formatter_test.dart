import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/utils/quantity_formatter.dart';

void main() {
  group('QuantityFormatter.format', () {
    test('menghapus nol desimal yang tidak diperlukan', () {
      expect(QuantityFormatter.format(2.5), '2.5');
      expect(QuantityFormatter.format(2.50), '2.5');
      expect(QuantityFormatter.format(2.0), '2');
      expect(QuantityFormatter.format(2.00), '2');
      expect(QuantityFormatter.format(2.05), '2.05');
      expect(QuantityFormatter.format(10.30), '10.3');
      expect(QuantityFormatter.format(0.05), '0.05');
      expect(QuantityFormatter.format(0.0), '0');
    });

    test('mempertahankan angka negatif jika diterima', () {
      expect(QuantityFormatter.format(-2.5), '-2.5');
    });

    test('menangani nilai non-finite tanpa melempar exception', () {
      expect(QuantityFormatter.format(double.nan), 'NaN');
      expect(QuantityFormatter.format(double.infinity), 'Infinity');
    });
  });
}
