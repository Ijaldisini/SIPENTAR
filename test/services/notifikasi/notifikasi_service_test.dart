import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sipentar/core/network/api_client.dart';
import 'package:sipentar/models/notifikasi/notifikasi_model.dart';
import 'package:sipentar/services/notifikasi/notifikasi_service.dart';

void main() {
  group('NotifikasiService', () {
    test(
      'mengambil daftar dari GET /notifikasi dan membaca token Sanctum',
      () async {
        var requestWasSent = false;

        final client = MockClient((request) async {
          requestWasSent = true;

          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/notifikasi');
          expect(request.headers['accept'], 'application/json');
          expect(request.headers['authorization'], 'Bearer test-token');

          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Data notifikasi berhasil diambil.',
              'data': [
                {
                  'id': 7,
                  'nama_bahan': 'Nutrisi A',
                  'kategori': 'nutrisi',
                  'jumlah_stok': '5.00',
                  'batas_minimum': '10.00',
                  'message': 'Stok Nutrisi A rendah. Sisa: 5.00 liter.',
                },
              ],
            }),
            200,
          );
        });

        final service = NotifikasiService(
          apiClient: ApiClient(client: client),
          tokenProvider: () async => '  test-token  ',
        );

        final result = await service.getNotifikasis();

        expect(requestWasSent, isTrue);
        expect(result, hasLength(1));
        expect(result.single, isA<NotifikasiModel>());
        expect(result.single.id, 7);
        expect(result.single.namaBahan, 'Nutrisi A');
        expect(result.single.jumlahStok, 5.0);
        expect(result.single.batasMinimum, 10.0);
        expect(result.single.isLow, isTrue);

        service.dispose();
      },
    );

    test('mengembalikan list kosong ketika tidak ada stok rendah', () async {
      final service = NotifikasiService(
        apiClient: ApiClient(
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'Data notifikasi berhasil diambil.',
                'data': <dynamic>[],
              }),
              200,
            );
          }),
        ),
        tokenProvider: () async => 'test-token',
      );

      final result = await service.getNotifikasis();

      expect(result, isEmpty);
      service.dispose();
    });

    test('melempar exception ketika token tidak tersedia', () async {
      var requestWasSent = false;
      final service = NotifikasiService(
        apiClient: ApiClient(
          client: MockClient((_) async {
            requestWasSent = true;
            return http.Response('{}', 200);
          }),
        ),
        tokenProvider: () async => '  ',
      );

      await expectLater(
        service.getNotifikasis(),
        throwsA(
          isA<NotifikasiServiceException>().having(
            (error) => error.message,
            'message',
            contains('Sesi login tidak ditemukan'),
          ),
        ),
      );

      expect(requestWasSent, isFalse);
      service.dispose();
    });

    test('menggunakan pesan backend saat request gagal', () async {
      final service = NotifikasiService(
        apiClient: ApiClient(
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Unauthenticated.',
                'data': null,
              }),
              401,
            );
          }),
        ),
        tokenProvider: () async => 'expired-token',
      );

      await expectLater(
        service.getNotifikasis(),
        throwsA(
          isA<NotifikasiServiceException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having((error) => error.message, 'message', 'Unauthenticated.'),
        ),
      );

      service.dispose();
    });

    test('menolak bentuk data yang bukan array', () async {
      final service = NotifikasiService(
        apiClient: ApiClient(
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'OK',
                'data': {'data': []},
              }),
              200,
            );
          }),
        ),
        tokenProvider: () async => 'test-token',
      );

      await expectLater(
        service.getNotifikasis(),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });

    test('menolak item notifikasi yang bukan object', () async {
      final service = NotifikasiService(
        apiClient: ApiClient(
          client: MockClient((_) async {
            return http.Response(
              jsonEncode({
                'success': true,
                'message': 'OK',
                'data': ['item-tidak-valid'],
              }),
              200,
            );
          }),
        ),
        tokenProvider: () async => 'test-token',
      );

      await expectLater(
        service.getNotifikasis(),
        throwsA(isA<FormatException>()),
      );

      service.dispose();
    });
  });
}
