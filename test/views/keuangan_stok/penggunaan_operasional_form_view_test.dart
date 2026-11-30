import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import 'package:sipentar/models/penggunaan_operasional/penggunaan_operasional_model.dart';
import 'package:sipentar/models/stok/stok_model.dart';
import 'package:sipentar/services/penggunaan_operasional/penggunaan_operasional_service.dart';
import 'package:sipentar/views/keuangan_stok/penggunaan_operasional_form_view.dart';

class _FakePenggunaanOperasionalService extends PenggunaanOperasionalService {
  int createCallCount = 0;
  int? lastStokId;
  DateTime? lastTanggal;
  double? lastJumlah;
  String? lastKeterangan;

  @override
  Future<PenggunaanOperasionalPageResult> getPenggunaanOperasionalPage({
    int page = 1,
    int perPage = 15,
    int? stokId,
    DateTime? from,
    DateTime? to,
  }) async {
    return const PenggunaanOperasionalPageResult(
      items: [],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
    );
  }

  @override
  Future<PenggunaanOperasionalModel> createPenggunaanOperasional({
    required int stokId,
    required DateTime tanggal,
    required double jumlah,
    String? keterangan,
  }) async {
    createCallCount++;
    lastStokId = stokId;
    lastTanggal = tanggal;
    lastJumlah = jumlah;
    lastKeterangan = keterangan;

    return PenggunaanOperasionalModel(
      id: 99,
      userId: 7,
      stokId: stokId,
      tanggal: DateTime(tanggal.year, tanggal.month, tanggal.day),
      jumlah: jumlah,
      keterangan: keterangan,
    );
  }

  @override
  void dispose() {}
}

StokModel _makeStock({
  int id = 3,
  String namaBahan = 'Nutrisi AB Mix',
  double jumlahStok = 5,
  String satuan = 'Liter',
}) {
  return StokModel(
    id: id,
    namaBahan: namaBahan,
    kategori: 'Nutrisi',
    satuan: satuan,
    jumlahStok: jumlahStok,
    batasMinimum: 1,
    isLow: jumlahStok <= 1,
  );
}

Future<void> _openForm(
  WidgetTester tester,
  PenggunaanOperasionalController controller,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => PenggunaanOperasionalFormView(
                      controller: controller,
                      stoks: [_makeStock()],
                    ),
                  ),
                );
              },
              child: const Text('Buka form'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Buka form'));
  await tester.pumpAndSettle();
}

void main() {
  group('PenggunaanOperasionalFormView', () {
    late _FakePenggunaanOperasionalService service;
    late PenggunaanOperasionalController controller;

    setUp(() {
      service = _FakePenggunaanOperasionalService();
      controller = PenggunaanOperasionalController(service: service);
    });

    tearDown(() {
      controller.dispose();
    });

    testWidgets('menampilkan stok dan jumlah yang tersedia', (tester) async {
      await _openForm(tester, controller);

      expect(find.text('Catat penggunaan'), findsOneWidget);
      expect(find.text('Nutrisi AB Mix'), findsOneWidget);
      expect(find.text('5 Liter'), findsOneWidget);
      expect(find.text('Jumlah penggunaan'), findsOneWidget);
      expect(find.text('Tanggal penggunaan'), findsOneWidget);
    });

    testWidgets('menolak jumlah yang melebihi stok tersedia', (tester) async {
      await _openForm(tester, controller);

      await tester.enterText(find.byType(TextFormField).first, '5,5');
      await tester.tap(find.text('Simpan penggunaan'));
      await tester.pumpAndSettle();

      expect(
        find.text('Jumlah melebihi stok tersedia (5 Liter).'),
        findsOneWidget,
      );
      expect(service.createCallCount, 0);
    });

    testWidgets('mengirim payload penggunaan setelah validasi berhasil', (
      tester,
    ) async {
      await _openForm(tester, controller);

      await tester.enterText(find.byType(TextFormField).first, '1,5');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Pemakaian harian',
      );
      await tester.tap(find.text('Simpan penggunaan'));
      await tester.pumpAndSettle();

      expect(service.createCallCount, 1);
      expect(service.lastStokId, 3);
      expect(service.lastJumlah, 1.5);
      expect(service.lastKeterangan, 'Pemakaian harian');
      expect(find.text('Buka form'), findsOneWidget);
    });
  });
}
