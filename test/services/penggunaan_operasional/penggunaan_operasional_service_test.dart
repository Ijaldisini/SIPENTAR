import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sipentar/core/network/api_client.dart';
import 'package:sipentar/services/penggunaan_operasional/penggunaan_operasional_service.dart';

void main() {
  group('PenggunaanOperasionalService', () {
    test('GET mengirim filter dan membaca metadata pagination', () async {
      late Uri requestedUri;
      late http.Request capturedRequest;

      final client = MockClient((request) async {
        capturedRequest = request;
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Daftar penggunaan operasional.',
            'data': {
              'data': [
                {
                  'id': 21,
                  'user_id': 3,
                  'stok_id': 8,
                  'tanggal': '2026-06-04',
                  'jumlah': '1.50',
                  'keterangan': null,
                },
              ],
              'links': {},
              'meta': {
                'current_page': 2,
                'last_page': 4,
                'per_page': 10,
                'total': 37,
              },
            },
          }),
          200,
        );
      });

      final service = PenggunaanOperasionalService(
        apiClient: ApiClient(client: client),
        tokenLoader: () async => 'test-token',
      );
      addTearDown(service.dispose);

      final result = await service.getPenggunaanOperasionalPage(
        page: 2,
        perPage: 10,
        stokId: 8,
        from: DateTime(2026, 6, 1, 14),
        to: DateTime(2026, 6, 30, 23),
      );

      expect(requestedUri.path, endsWith('/penggunaan-operasional'));
      expect(requestedUri.queryParameters, {
        'page': '2',
        'per_page': '10',
        'stok_id': '8',
        'from': '2026-06-01',
        'to': '2026-06-30',
      });
      expect(capturedRequest.headers['Authorization'], 'Bearer test-token');
      expect(result.items, hasLength(1));
      expect(result.items.single.id, 21);
      expect(result.items.single.jumlah, 1.5);
      expect(result.currentPage, 2);
      expect(result.lastPage, 4);
      expect(result.perPage, 10);
      expect(result.total, 37);
      expect(result.hasMore, isTrue);
    });

    test('POST mengirim field sesuai kontrak tanpa user_id', () async {
      late Map<String, dynamic> capturedBody;
      late http.Request capturedRequest;

      final client = MockClient((request) async {
        capturedRequest = request;
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;

        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Penggunaan operasional berhasil dicatat.',
            'data': {
              'id': 22,
              'user_id': 3,
              'stok_id': 8,
              'tanggal': '2026-06-05',
              'jumlah': '0.75',
              'keterangan': 'Pemakaian nutrisi',
            },
          }),
          201,
        );
      });

      final service = PenggunaanOperasionalService(
        apiClient: ApiClient(client: client),
        tokenLoader: () async => 'test-token',
      );
      addTearDown(service.dispose);

      final result = await service.createPenggunaanOperasional(
        stokId: 8,
        tanggal: DateTime(2026, 6, 5, 16, 30),
        jumlah: 0.75,
        keterangan: '  Pemakaian nutrisi  ',
      );

      expect(capturedRequest.method, 'POST');
      expect(capturedRequest.url.path, endsWith('/penggunaan-operasional'));
      expect(capturedRequest.headers['Authorization'], 'Bearer test-token');
      expect(capturedBody, {
        'stok_id': 8,
        'tanggal': '2026-06-05',
        'jumlah': 0.75,
        'keterangan': 'Pemakaian nutrisi',
      });
      expect(capturedBody.containsKey('user_id'), isFalse);
      expect(result.id, 22);
      expect(result.userId, 3);
      expect(result.jumlah, 0.75);
    });

    test('POST mengirim keterangan null saat kosong', () async {
      late Map<String, dynamic> capturedBody;

      final client = MockClient((request) async {
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 23,
              'user_id': 3,
              'stok_id': 8,
              'tanggal': '2026-06-06',
              'jumlah': 1,
              'keterangan': null,
            },
          }),
          201,
        );
      });

      final service = PenggunaanOperasionalService(
        apiClient: ApiClient(client: client),
        tokenLoader: () async => 'test-token',
      );
      addTearDown(service.dispose);

      await service.createPenggunaanOperasional(
        stokId: 8,
        tanggal: DateTime(2026, 6, 6),
        jumlah: 1,
        keterangan: '   ',
      );

      expect(capturedBody['keterangan'], isNull);
    });

    test('mengembalikan pesan validasi backend', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Data tidak valid.',
            'errors': {
              'jumlah': ['Jumlah penggunaan minimal 0.01.'],
            },
          }),
          422,
        );
      });

      final service = PenggunaanOperasionalService(
        apiClient: ApiClient(client: client),
        tokenLoader: () async => 'test-token',
      );
      addTearDown(service.dispose);

      expect(
        () => service.createPenggunaanOperasional(
          stokId: 8,
          tanggal: DateTime(2026, 6, 6),
          jumlah: 1,
        ),
        throwsA(
          isA<PenggunaanOperasionalServiceException>().having(
            (error) => error.message,
            'message',
            'Jumlah penggunaan minimal 0.01.',
          ),
        ),
      );
    });

    test('gagal dengan exception saat token tidak tersedia', () async {
      final client = MockClient((request) async {
        fail('Request tidak boleh dikirim tanpa token.');
      });

      final service = PenggunaanOperasionalService(
        apiClient: ApiClient(client: client),
        tokenLoader: () async => null,
      );
      addTearDown(service.dispose);

      expect(
        () => service.getPenggunaanOperasionalPage(),
        throwsA(isA<PenggunaanOperasionalServiceException>()),
      );
    });
  });
}
