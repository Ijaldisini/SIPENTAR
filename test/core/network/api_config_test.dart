import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/core/network/api_config.dart';

void main() {
  group('ApiConfig', () {
    test('base URL memuat prefix API dan tidak diakhiri slash', () {
      expect(ApiConfig.baseUrl, isNotEmpty);
      expect(ApiConfig.baseUrl, endsWith('/api/v1'));
      expect(ApiConfig.baseUrl, isNot(endsWith('/')));
    });

    test('timeout koneksi menggunakan nilai standar 30 detik', () {
      expect(ApiConfig.connectionTimeout, const Duration(seconds: 30));
    });
  });
}
