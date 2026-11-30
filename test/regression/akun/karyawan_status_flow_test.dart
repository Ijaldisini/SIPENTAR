import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/akun/karyawan_controller.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/services/akun/karyawan_service.dart';
import 'package:sipentar/views/akun/akun_karyawan_detail_view.dart';
import 'package:sipentar/views/akun/widgets/employee_status_badge.dart';

class _InMemoryKaryawanService extends KaryawanService {
  _InMemoryKaryawanService(this.employee) : super(tokenProvider: _provideToken);

  static Future<String?> _provideToken() async => 'regression-test-token';

  UserModel employee;
  bool? lastSubmittedIsActive;
  int updateCallCount = 0;
  KaryawanServiceException? updateError;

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
  Future<UserModel> getEmployeeById({required int id}) async {
    if (id != employee.id) {
      throw const KaryawanServiceException('Karyawan tidak ditemukan.', 404);
    }
    return employee;
  }

  @override
  Future<UserModel> updateEmployee({
    required int id,
    required String nama,
    required String username,
    String? password,
    bool? isActive,
  }) async {
    updateCallCount++;
    lastSubmittedIsActive = isActive;

    if (updateError != null) {
      throw updateError!;
    }

    employee = UserModel(
      id: id,
      nama: nama,
      username: username,
      role: employee.role,
      isActive: isActive ?? employee.isActive,
    );

    return employee;
  }
}

/// Test host yang mewakili hand-off data daftar karyawan ke halaman detail.
/// Halaman detail dan edit yang digunakan adalah widget produksi.
class _KaryawanListHost extends StatefulWidget {
  const _KaryawanListHost({required this.controller});

  final KaryawanController controller;

  @override
  State<_KaryawanListHost> createState() => _KaryawanListHostState();
}

class _KaryawanListHostState extends State<_KaryawanListHost> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar karyawan')),
      body: ListView(
        children: widget.controller.employees.map((user) {
          final employee = <String, String>{
            'id': user.id.toString(),
            'name': user.nama,
            'username': user.username,
            'role': user.role,
            'status': user.isActive ? 'Aktif' : 'Nonaktif',
          };

          return ListTile(
            key: ValueKey('employee-row-${user.id}'),
            title: Text(user.nama),
            subtitle: Text(user.username),
            trailing: EmployeeStatusBadge(
              isActive: user.isActive,
              compact: true,
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AkunKaryawanDetailView(
                    employee: employee,
                    controller: widget.controller,
                  ),
                ),
              );
            },
          );
        }).toList(),
      ),
    );
  }
}

void main() {
  group('Regression alur status karyawan', () {
    late _InMemoryKaryawanService service;
    late KaryawanController controller;

    UserModel makeEmployee({required bool isActive}) {
      return UserModel(
        id: 7,
        nama: 'Nadia',
        username: 'nadia',
        role: 'pegawai',
        isActive: isActive,
      );
    }

    Future<void> pumpList(WidgetTester tester) async {
      await controller.loadEmployees();
      await tester.pumpWidget(
        MaterialApp(home: _KaryawanListHost(controller: controller)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openDetailAndEditor(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('employee-row-7')));
      await tester.pumpAndSettle();
      expect(find.text('Detail akun karyawan'), findsOneWidget);

      await tester.tap(find.text('Edit akun'));
      await tester.pumpAndSettle();
      expect(find.text('Edit akun karyawan'), findsOneWidget);
    }

    Future<void> chooseStatus(WidgetTester tester, String status) async {
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is DropdownButtonFormField<String>,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(status).last);
      await tester.pumpAndSettle();
    }

    setUp(() {
      service = _InMemoryKaryawanService(makeEmployee(isActive: true));
      controller = KaryawanController(karyawanService: service);
    });

    tearDown(() {
      controller.dispose();
    });

    testWidgets(
      'status Aktif berubah menjadi Nonaktif dan konsisten di detail serta daftar',
      (tester) async {
        await pumpList(tester);
        await openDetailAndEditor(tester);
        await chooseStatus(tester, 'Nonaktif');

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(service.updateCallCount, 1);
        expect(service.lastSubmittedIsActive, isFalse);
        expect(controller.selectedEmployee?.isActive, isFalse);
        expect(controller.employees.single.isActive, isFalse);
        expect(find.text('Detail akun karyawan'), findsOneWidget);
        expect(find.text('Nonaktif'), findsOneWidget);

        await tester.tap(find.text('Kembali'));
        await tester.pumpAndSettle();

        expect(find.text('Daftar karyawan'), findsOneWidget);
        expect(find.text('Nonaktif'), findsOneWidget);
      },
    );

    testWidgets(
      'status Nonaktif dapat diaktifkan kembali dan konsisten di daftar',
      (tester) async {
        service.employee = makeEmployee(isActive: false);

        await pumpList(tester);
        await openDetailAndEditor(tester);
        await chooseStatus(tester, 'Aktif');

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(service.lastSubmittedIsActive, isTrue);
        expect(controller.selectedEmployee?.isActive, isTrue);
        expect(controller.employees.single.isActive, isTrue);
        expect(find.text('Aktif'), findsOneWidget);

        await tester.tap(find.text('Kembali'));
        await tester.pumpAndSettle();

        expect(find.text('Daftar karyawan'), findsOneWidget);
        expect(find.text('Aktif'), findsOneWidget);
      },
    );

    testWidgets(
      'penolakan backend tidak mengubah status yang terlihat setelah batal edit',
      (tester) async {
        service.updateError = const KaryawanServiceException(
          'Status akun tidak dapat diperbarui.',
          403,
        );

        await pumpList(tester);
        await openDetailAndEditor(tester);
        await chooseStatus(tester, 'Nonaktif');

        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(service.lastSubmittedIsActive, isFalse);
        expect(
          find.text('Status akun tidak dapat diperbarui.'),
          findsOneWidget,
        );
        expect(find.text('Edit akun karyawan'), findsOneWidget);
        expect(controller.selectedEmployee?.isActive, isTrue);
        expect(controller.employees.single.isActive, isTrue);

        // SnackBar error melayang di area bawah dan dapat menutupi tombol Batal.
        // Tutup SnackBar terlebih dahulu agar tap mengenai tombol halaman edit.
        tester
            .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
            .hideCurrentSnackBar();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        expect(find.text('Detail akun karyawan'), findsOneWidget);
        expect(find.text('Aktif'), findsOneWidget);
        expect(controller.selectedEmployee?.isActive, isTrue);
      },
    );
  });
}
