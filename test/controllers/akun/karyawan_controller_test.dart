import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/akun/karyawan_controller.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/services/akun/karyawan_service.dart';

class FakeKaryawanService extends KaryawanService {
  FakeKaryawanService() : super(tokenProvider: _tokenProvider);

  static Future<String?> _tokenProvider() async => 'test-token';

  UserModel employee = const UserModel(
    id: 7,
    nama: 'Nadia',
    username: 'nadia',
    role: 'pegawai',
    isActive: true,
  );

  UserModel? updateResult;
  KaryawanServiceException? updateError;
  Completer<UserModel>? updateCompleter;

  bool? receivedIsActive;
  int updateCallCount = 0;

  @override
  Future<KaryawanPageResult> getEmployeesPage({
    int page = 1,
    int perPage = 15,
  }) async {
    return KaryawanPageResult(
      employees: [employee],
      currentPage: page,
      lastPage: 1,
      total: 1,
    );
  }

  @override
  Future<UserModel> getEmployeeById({required int id}) async => employee;

  @override
  Future<UserModel> updateEmployee({
    required int id,
    required String nama,
    required String username,
    String? password,
    bool? isActive,
  }) async {
    updateCallCount++;
    receivedIsActive = isActive;

    if (updateError != null) {
      throw updateError!;
    }

    if (updateCompleter != null) {
      return updateCompleter!.future;
    }

    return updateResult ?? employee;
  }
}

void main() {
  group('KaryawanController status aktif/nonaktif', () {
    late FakeKaryawanService service;
    late KaryawanController controller;

    setUp(() {
      service = FakeKaryawanService();
      controller = KaryawanController(karyawanService: service);
    });

    tearDown(() {
      controller.dispose();
    });

    Future<void> loadInitialEmployee() async {
      await controller.loadEmployees();
      await controller.loadEmployeeDetail(id: service.employee.id);
    }

    test(
      'meneruskan status aktif dan menyinkronkan daftar serta detail',
      () async {
        await loadInitialEmployee();
        service.updateResult = const UserModel(
          id: 7,
          nama: 'Nadia',
          username: 'nadia',
          role: 'pegawai',
          isActive: true,
        );

        final result = await controller.updateEmployee(
          id: 7,
          nama: 'Nadia',
          username: 'nadia',
          isActive: true,
        );

        expect(service.receivedIsActive, isTrue);
        expect(result?.isActive, isTrue);
        expect(controller.employees.single.isActive, isTrue);
        expect(controller.selectedEmployee?.isActive, isTrue);
        expect(controller.isSubmitting, isFalse);
        expect(controller.errorMessage, isNull);
      },
    );

    test('meneruskan status nonaktif dan memperbarui state lokal', () async {
      await loadInitialEmployee();
      service.updateResult = const UserModel(
        id: 7,
        nama: 'Nadia',
        username: 'nadia',
        role: 'pegawai',
        isActive: false,
      );

      final result = await controller.updateEmployee(
        id: 7,
        nama: 'Nadia',
        username: 'nadia',
        isActive: false,
      );

      expect(service.receivedIsActive, isFalse);
      expect(result?.isActive, isFalse);
      expect(controller.employees.single.isActive, isFalse);
      expect(controller.selectedEmployee?.isActive, isFalse);
    });

    test('tetap kompatibel saat isActive tidak disertakan', () async {
      await loadInitialEmployee();
      service.updateResult = const UserModel(
        id: 7,
        nama: 'Nadia Putri',
        username: 'nadia',
        role: 'pegawai',
        isActive: true,
      );

      final result = await controller.updateEmployee(
        id: 7,
        nama: 'Nadia Putri',
        username: 'nadia',
      );

      expect(service.receivedIsActive, isNull);
      expect(result?.nama, 'Nadia Putri');
    });

    test('menjaga data lama dan menampilkan error saat update gagal', () async {
      await loadInitialEmployee();
      service.updateError = const KaryawanServiceException(
        'Status karyawan tidak dapat diubah.',
        403,
      );

      final result = await controller.updateEmployee(
        id: 7,
        nama: 'Nadia',
        username: 'nadia',
        isActive: false,
      );

      expect(result, isNull);
      expect(controller.errorMessage, 'Status karyawan tidak dapat diubah.');
      expect(controller.employees.single.isActive, isTrue);
      expect(controller.selectedEmployee?.isActive, isTrue);
      expect(controller.isSubmitting, isFalse);
    });

    test(
      'mengabaikan submit kedua saat update pertama masih berjalan',
      () async {
        await loadInitialEmployee();
        final completer = Completer<UserModel>();
        service.updateCompleter = completer;

        final firstUpdate = controller.updateEmployee(
          id: 7,
          nama: 'Nadia',
          username: 'nadia',
          isActive: false,
        );

        await Future<void>.delayed(Duration.zero);
        expect(controller.isSubmitting, isTrue);

        final secondUpdate = await controller.updateEmployee(
          id: 7,
          nama: 'Nadia',
          username: 'nadia',
          isActive: true,
        );

        expect(secondUpdate, isNull);
        expect(service.updateCallCount, 1);

        const updatedEmployee = UserModel(
          id: 7,
          nama: 'Nadia',
          username: 'nadia',
          role: 'pegawai',
          isActive: false,
        );
        completer.complete(updatedEmployee);

        final result = await firstUpdate;

        expect(result?.isActive, isFalse);
        expect(controller.employees.single.isActive, isFalse);
        expect(controller.selectedEmployee?.isActive, isFalse);
        expect(controller.isSubmitting, isFalse);
      },
    );
  });
}
