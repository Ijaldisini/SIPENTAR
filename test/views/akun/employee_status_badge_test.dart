import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sipentar/controllers/akun/karyawan_controller.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/services/akun/karyawan_service.dart';
import 'package:sipentar/views/akun/akun_karyawan_detail_view.dart';
import 'package:sipentar/views/akun/widgets/employee_status_badge.dart';

class _DetailKaryawanService extends KaryawanService {
  _DetailKaryawanService(this.result)
    : super(tokenProvider: _testTokenProvider);

  final UserModel result;

  static Future<String?> _testTokenProvider() async => 'test-token';

  @override
  Future<UserModel> getEmployeeById({required int id}) async => result;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('EmployeeStatusBadge', () {
    testWidgets('menampilkan label Aktif untuk akun aktif', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: EmployeeStatusBadge(isActive: true)),
        ),
      );

      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Nonaktif'), findsNothing);
    });

    testWidgets('menampilkan label Nonaktif untuk akun nonaktif', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: EmployeeStatusBadge(isActive: false)),
        ),
      );

      expect(find.text('Nonaktif'), findsOneWidget);
      expect(find.text('Aktif'), findsNothing);
    });
  });

  group('AkunKaryawanDetailView status', () {
    testWidgets('status detail mengikuti UserModel dari backend', (
      tester,
    ) async {
      final controller = KaryawanController(
        karyawanService: _DetailKaryawanService(
          const UserModel(
            id: 7,
            nama: 'Nadia',
            username: 'nadia',
            role: 'pegawai',
            isActive: false,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AkunKaryawanDetailView(
            employee: {
              'id': '7',
              'name': 'Nadia',
              'username': 'nadia',
              'role': 'pegawai',
              // Status awal sengaja berbeda; response detail harus menang.
              'status': 'Aktif',
            },
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nonaktif'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    });

    testWidgets('status detail menampilkan Aktif untuk akun aktif', (
      tester,
    ) async {
      final controller = KaryawanController(
        karyawanService: _DetailKaryawanService(
          const UserModel(
            id: 8,
            nama: 'Raka',
            username: 'raka',
            role: 'pegawai',
            isActive: true,
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AkunKaryawanDetailView(
            employee: {
              'id': '8',
              'name': 'Raka',
              'username': 'raka',
              'role': 'pegawai',
              'status': 'Nonaktif',
            },
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aktif'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    });
  });
}
