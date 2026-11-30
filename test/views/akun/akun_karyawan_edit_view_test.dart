import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/akun/karyawan_controller.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/services/akun/karyawan_service.dart';
import 'package:sipentar/views/akun/akun_karyawan_edit_view.dart';

class _RecordingKaryawanService extends KaryawanService {
  _RecordingKaryawanService() : super(tokenProvider: _tokenProvider);

  static Future<String?> _tokenProvider() async => 'test-token';

  bool? receivedIsActive;
  int updateCallCount = 0;
  KaryawanServiceException? updateError;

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

    return UserModel(
      id: id,
      nama: nama,
      username: username,
      role: 'pegawai',
      isActive: isActive ?? true,
    );
  }
}

class _EditorHost extends StatefulWidget {
  const _EditorHost({
    required this.controller,
    required this.employee,
    super.key,
  });

  final KaryawanController controller;
  final Map<String, String> employee;

  @override
  State<_EditorHost> createState() => _EditorHostState();
}

class _EditorHostState extends State<_EditorHost> {
  Map<String, String>? result;

  Future<void> openEditor() async {
    final updatedEmployee = await Navigator.of(context)
        .push<Map<String, String>>(
          MaterialPageRoute(
            builder: (_) => AkunKaryawanEditView(
              employee: Map<String, String>.from(widget.employee),
              controller: widget.controller,
            ),
          ),
        );

    if (!mounted) return;
    setState(() => result = updatedEmployee);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: openEditor,
          child: const Text('Buka edit'),
        ),
      ),
    );
  }
}

void main() {
  group('AkunKaryawanEditView status aktif/nonaktif', () {
    late _RecordingKaryawanService service;
    late KaryawanController controller;
    late GlobalKey<_EditorHostState> hostKey;

    const employee = <String, String>{
      'id': '7',
      'name': 'Nadia',
      'username': 'nadia',
      'role': 'pegawai',
      'status': 'Aktif',
    };

    setUp(() {
      service = _RecordingKaryawanService();
      controller = KaryawanController(karyawanService: service);
      hostKey = GlobalKey<_EditorHostState>();
    });

    tearDown(() {
      controller.dispose();
    });

    Future<void> pumpEditor(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: _EditorHost(
            key: hostKey,
            controller: controller,
            employee: employee,
          ),
        ),
      );
      await tester.tap(find.text('Buka edit'));
      await tester.pumpAndSettle();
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

    testWidgets('mengirim status Nonaktif dan mengembalikannya ke detail', (
      tester,
    ) async {
      await pumpEditor(tester);
      await chooseStatus(tester, 'Nonaktif');

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(service.updateCallCount, 1);
      expect(service.receivedIsActive, isFalse);
      expect(hostKey.currentState?.result?['status'], 'Nonaktif');
      expect(controller.isSubmitting, isFalse);
    });

    testWidgets('mengirim status Aktif saat pilihan dropdown Aktif', (
      tester,
    ) async {
      await pumpEditor(tester);

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(service.updateCallCount, 1);
      expect(service.receivedIsActive, isTrue);
      expect(hostKey.currentState?.result?['status'], 'Aktif');
    });

    testWidgets('menampilkan error backend dan tetap di halaman edit', (
      tester,
    ) async {
      service.updateError = const KaryawanServiceException(
        'Status akun tidak dapat diperbarui.',
        403,
      );

      await pumpEditor(tester);
      await chooseStatus(tester, 'Nonaktif');

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(service.receivedIsActive, isFalse);
      expect(find.text('Status akun tidak dapat diperbarui.'), findsOneWidget);
      expect(find.text('Edit akun karyawan'), findsOneWidget);
      expect(hostKey.currentState?.result, isNull);
    });
  });
}
