import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/models/penggunaan_operasional/penggunaan_operasional_model.dart';
import 'package:sipentar/models/stok/stok_model.dart';
import 'package:sipentar/services/penggunaan_operasional/penggunaan_operasional_service.dart';
import 'package:sipentar/views/keuangan_stok/penggunaan_operasional_history_section.dart';

class _FakePenggunaanOperasionalService extends PenggunaanOperasionalService {
  Future<PenggunaanOperasionalPageResult> Function(int page)? pageHandler;

  @override
  Future<PenggunaanOperasionalPageResult> getPenggunaanOperasionalPage({
    int page = 1,
    int perPage = 15,
    int? stokId,
    DateTime? from,
    DateTime? to,
  }) {
    final handler = pageHandler;
    if (handler == null) throw StateError('pageHandler belum diatur.');
    return handler(page);
  }

  @override
  void dispose() {}
}

StokModel _stock() => const StokModel(
  id: 3,
  namaBahan: 'Nutrisi AB Mix',
  kategori: 'Nutrisi',
  satuan: 'Liter',
  jumlahStok: 8,
  batasMinimum: 1,
  isLow: false,
);

PenggunaanOperasionalModel _usage(int id) => PenggunaanOperasionalModel(
  id: id,
  userId: 7,
  stokId: 3,
  tanggal: DateTime(2026, 11, 20),
  jumlah: 1.5,
  keterangan: 'Pemakaian harian',
  user: const UserModel(
    id: 7,
    nama: 'Siti Aminah',
    username: 'siti',
    role: 'pegawai',
  ),
  stok: _stock(),
);

void main() {
  group('PenggunaanOperasionalHistorySection', () {
    late _FakePenggunaanOperasionalService service;
    late PenggunaanOperasionalController controller;

    setUp(() {
      service = _FakePenggunaanOperasionalService();
      controller = PenggunaanOperasionalController(service: service);
    });

    tearDown(() => controller.dispose());

    Future<void> pumpSection(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PenggunaanOperasionalHistorySection(
                controller: controller,
                stoks: [_stock()],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('menampilkan data penggunaan beserta pengguna dan stok', (
      tester,
    ) async {
      service.pageHandler = (_) async => PenggunaanOperasionalPageResult(
        items: [_usage(1)],
        currentPage: 1,
        lastPage: 1,
        perPage: 15,
        total: 1,
      );
      await controller.loadPenggunaanOperasional();

      await pumpSection(tester);

      expect(find.text('Riwayat penggunaan'), findsOneWidget);
      expect(find.text('Nutrisi AB Mix'), findsOneWidget);
      expect(find.textContaining('Siti Aminah'), findsOneWidget);
      expect(find.text('-1.5 Liter'), findsOneWidget);
      expect(find.text('Pemakaian harian'), findsOneWidget);
    });

    testWidgets('menampilkan empty state ketika belum ada riwayat', (
      tester,
    ) async {
      service.pageHandler = (_) async => const PenggunaanOperasionalPageResult(
        items: [],
        currentPage: 1,
        lastPage: 1,
        perPage: 15,
        total: 0,
      );
      await controller.loadPenggunaanOperasional();

      await pumpSection(tester);

      expect(
        find.text('Belum ada penggunaan stok yang tercatat.'),
        findsOneWidget,
      );
    });

    testWidgets('menampilkan error state dan tombol coba lagi', (tester) async {
      service.pageHandler = (_) async {
        throw const PenggunaanOperasionalServiceException(
          'Sesi login tidak ditemukan.',
          401,
        );
      };
      await controller.loadPenggunaanOperasional();

      await pumpSection(tester);

      expect(find.text('Sesi login tidak ditemukan.'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('memuat halaman riwayat berikutnya', (tester) async {
      service.pageHandler = (page) async => PenggunaanOperasionalPageResult(
        items: [_usage(page)],
        currentPage: page,
        lastPage: 2,
        perPage: 15,
        total: 2,
      );
      await controller.loadPenggunaanOperasional();

      await pumpSection(tester);
      await tester.tap(find.text('Muat riwayat lainnya'));
      await tester.pumpAndSettle();

      expect(controller.currentPage, 2);
      expect(controller.items.map((item) => item.id), [1, 2]);
    });
  });
}
