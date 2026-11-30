import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sipentar/core/network/api_client.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/services/akun/karyawan_service.dart';

void main() {
  const token = 'test-bearer-token';

  Map<String, dynamic> userJson({int id = 7, bool isActive = true}) {
    return {
      'id': id,
      'nama': 'Karyawan Uji',
      'username': 'pegawai_uji',
      'role': 'pegawai',
      'is_active': isActive,
    };
  }

  Map<String, dynamic> successResponse(Object data, {String message = 'OK'}) {
    return {'success': true, 'message': message, 'data': data};
  }

  KaryawanService createService(
    Future<http.Response> Function(http.Request request) handler, {
    Future<String?> Function()? tokenProvider,
  }) {
    return KaryawanService(
      apiClient: ApiClient(client: MockClient(handler)),
      tokenProvider: tokenProvider ?? () async => token,
    );
  }

  group('KaryawanService.updateEmployee', () {
    test(
      'mengirim is_active false dan membaca status nonaktif dari response',
      () async {
        late Map<String, dynamic> requestBody;
        final service = createService((request) async {
          expect(request.method, 'PUT');
          expect(request.url.path, '/api/v1/karyawan/7');
          expect(
            request.headers['Authorization'] ??
                request.headers['authorization'],
            'Bearer $token',
          );
          requestBody = jsonDecode(request.body) as Map<String, dynamic>;

          return http.Response(
            jsonEncode(successResponse(userJson(isActive: false))),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        addTearDown(service.dispose);

        final updated = await service.updateEmployee(
          id: 7,
          nama: ' Karyawan Uji ',
          username: ' pegawai_uji ',
          isActive: false,
        );

        expect(requestBody, {
          'nama': 'Karyawan Uji',
          'username': 'pegawai_uji',
          'is_active': false,
        });
        expect(updated, isA<UserModel>());
        expect(updated.isActive, isFalse);
      },
    );

    test(
      'mengirim is_active true untuk mengaktifkan kembali karyawan',
      () async {
        late Map<String, dynamic> requestBody;
        final service = createService((request) async {
          requestBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(successResponse(userJson(isActive: true))),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        addTearDown(service.dispose);

        final updated = await service.updateEmployee(
          id: 7,
          nama: 'Karyawan Uji',
          username: 'pegawai_uji',
          isActive: true,
        );

        expect(requestBody['is_active'], isTrue);
        expect(updated.isActive, isTrue);
      },
    );

    test(
      'tidak mengirim is_active bila pemanggil lama tidak menyediakannya',
      () async {
        late Map<String, dynamic> requestBody;
        final service = createService((request) async {
          requestBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(successResponse(userJson())),
            200,
            headers: {'content-type': 'application/json'},
          );
        });
        addTearDown(service.dispose);

        await service.updateEmployee(
          id: 7,
          nama: 'Karyawan Uji',
          username: 'pegawai_uji',
        );

        expect(requestBody.containsKey('is_active'), isFalse);
      },
    );

    test('tetap mengirim password hanya ketika diisi', () async {
      late Map<String, dynamic> requestBody;
      final service = createService((request) async {
        requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(successResponse(userJson())),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(service.dispose);

      await service.updateEmployee(
        id: 7,
        nama: 'Karyawan Uji',
        username: 'pegawai_uji',
        password: 'password-baru',
        isActive: false,
      );

      expect(requestBody['password'], 'password-baru');
      expect(requestBody['is_active'], isFalse);
    });

    test('meneruskan error 403 dari backend', () async {
      final service = createService((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Status pemilik tidak dapat diubah.',
          }),
          403,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(service.dispose);

      await expectLater(
        service.updateEmployee(
          id: 7,
          nama: 'Pemilik',
          username: 'pemilik',
          isActive: false,
        ),
        throwsA(
          isA<KaryawanServiceException>()
              .having((error) => error.statusCode, 'statusCode', 403)
              .having(
                (error) => error.message,
                'message',
                'Status pemilik tidak dapat diubah.',
              ),
        ),
      );
    });
  });

  group('KaryawanService data reading', () {
    test('membaca status aktif dan nonaktif dari daftar karyawan', () async {
      final service = createService((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/karyawan');
        expect(request.url.queryParameters['page'], '1');
        expect(request.url.queryParameters['per_page'], '15');

        return http.Response(
          jsonEncode(
            successResponse({
              'data': [
                userJson(id: 1, isActive: true),
                userJson(id: 2, isActive: false),
              ],
              'links': <String, dynamic>{},
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 15,
                'total': 2,
              },
            }),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(service.dispose);

      final result = await service.getEmployeesPage();

      expect(result.employees, hasLength(2));
      expect(result.employees[0].isActive, isTrue);
      expect(result.employees[1].isActive, isFalse);
      expect(result.total, 2);
    });

    test('membaca status karyawan dari endpoint detail', () async {
      final service = createService((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/karyawan/7');
        return http.Response(
          jsonEncode(successResponse(userJson(isActive: false))),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      addTearDown(service.dispose);

      final employee = await service.getEmployeeById(id: 7);

      expect(employee.isActive, isFalse);
    });

    test('menolak request saat token tidak tersedia', () async {
      var requestSent = false;
      final service = createService((request) async {
        requestSent = true;
        return http.Response('{}', 200);
      }, tokenProvider: () async => '  ');
      addTearDown(service.dispose);

      await expectLater(
        service.getEmployeeById(id: 7),
        throwsA(isA<KaryawanServiceException>()),
      );
      expect(requestSent, isFalse);
    });

    test('melempar FormatException untuk response non-JSON', () async {
      final service = createService((request) async {
        return http.Response('not-json', 200);
      });
      addTearDown(service.dispose);

      await expectLater(
        service.getEmployeeById(id: 7),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
