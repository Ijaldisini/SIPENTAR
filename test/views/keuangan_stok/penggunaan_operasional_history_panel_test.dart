import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sipentar/controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import 'package:sipentar/core/network/api_client.dart';
import 'package:sipentar/models/auth/user_model.dart';
import 'package:sipentar/models/penggunaan_operasional/penggunaan_operasional_model.dart';
import 'package:sipentar/models/stok/stok_model.dart';
import 'package:sipentar/services/penggunaan_operasional/penggunaan_operasional_service.dart';
import 'package:sipentar/views/keuangan_stok/penggunaan_operasional_history_panel.dart';

class _FakePenggunaanService extends PenggunaanOperasionalService {
  _FakePenggunaanService(this.result)
    : super(
        apiClient: ApiClient(
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        tokenLoader: _tokenProvider,
      );

  static Future<String?> _tokenProvider() async => 'test-token';

  final PenggunaanOperasionalPageResult result;

  @override
  Future<PenggunaanOperasionalPageResult> getPenggunaanOperasionalPage({
    int page = 1,
    int perPage = 15,
    int? stokId,
    DateTime? from,
    DateTime? to,
  }) async {
    return result;
  }
}

String _textData(Widget widget) {
  if (widget is! Text) return '';
  return widget.data ?? widget.textSpan?.toPlainText() ?? '';
}

void main() {
  group('PenggunaanOperasionalHistoryPanel', () {
    late PenggunaanOperasionalController controller;

    setUp(() {
      final item = PenggunaanOperasionalModel(
        id: 10,
        userId: 3,
        stokId: 5,
        tanggal: DateTime(2026, 11, 30),
        jumlah: 2.5,
        keterangan: 'Pemakaian untuk perawatan tanaman',
        user: const UserModel(
          id: 3,
          nama: 'Nadia',
          username: 'nadia',
          role: 'pegawai',
        ),
        stok: const StokModel(
          id: 5,
          namaBahan: 'Nutrisi AB Mix',
          kategori: 'Nutrisi',
          satuan: 'liter',
          jumlahStok: 10,
          batasMinimum: 2,
          isLow: false,
        ),
      );

      controller = PenggunaanOperasionalController(
        service: _FakePenggunaanService(
          PenggunaanOperasionalPageResult(
            items: [item],
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: 1,
          ),
        ),
      );
    });

    tearDown(() => controller.dispose());

    testWidgets('menampilkan riwayat dari model API', (tester) async {
      await controller.loadPenggunaanOperasional();

      // Verifikasi data fixture agar kegagalan dapat dibedakan antara parsing
      // model/controller dan rendering widget.
      expect(controller.items, hasLength(1));
      expect(controller.items.single.jumlah, 2.5);
      expect(controller.items.single.stok?.satuan.toLowerCase(), 'liter');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PenggunaanOperasionalHistoryPanel(
              controller: controller,
              onRefresh: () {},
              onLoadMore: () {},
            ),
          ),
        ),
      );

      expect(find.text('Riwayat penggunaan stok'), findsOneWidget);
      expect(find.text('Nutrisi AB Mix'), findsOneWidget);
      expect(find.text('30/11/2026 • Nadia'), findsOneWidget);
      expect(find.text('Pemakaian untuk perawatan tanaman'), findsOneWidget);

      // Tidak rapuh terhadap kapitalisasi satuan dari resource backend
      // (misalnya "liter", "Liter", atau "LITER").
      final quantityFinder = find.byWidgetPredicate((widget) {
        final rendered = _textData(widget).toLowerCase();
        return rendered.contains('2.5') && rendered.contains('liter');
      });
      final renderedTexts = tester
          .widgetList<Text>(find.byType(Text))
          .map(_textData)
          .where((value) => value.isNotEmpty)
          .toList();

      expect(
        quantityFinder,
        findsOneWidget,
        reason:
            'Teks jumlah/satuan tidak ditemukan. Text yang dirender: $renderedTexts',
      );
    });

    testWidgets('menampilkan state kosong ketika belum ada catatan', (
      tester,
    ) async {
      final emptyController = PenggunaanOperasionalController(
        service: _FakePenggunaanService(
          const PenggunaanOperasionalPageResult(
            items: [],
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: 0,
          ),
        ),
      );
      addTearDown(emptyController.dispose);
      await emptyController.loadPenggunaanOperasional();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PenggunaanOperasionalHistoryPanel(
              controller: emptyController,
              onRefresh: () {},
              onLoadMore: () {},
            ),
          ),
        ),
      );

      expect(
        find.text('Belum ada penggunaan stok yang tercatat.'),
        findsOneWidget,
      );
    });
  });
}
