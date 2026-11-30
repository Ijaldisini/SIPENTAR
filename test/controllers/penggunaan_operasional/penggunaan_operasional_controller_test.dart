import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import 'package:sipentar/models/penggunaan_operasional/penggunaan_operasional_model.dart';
import 'package:sipentar/services/penggunaan_operasional/penggunaan_operasional_service.dart';

void main() {
  group('PenggunaanOperasionalController', () {
    late FakePenggunaanOperasionalService service;
    late PenggunaanOperasionalController controller;

    setUp(() {
      service = FakePenggunaanOperasionalService();
      controller = PenggunaanOperasionalController(service: service);
    });

    tearDown(() {
      controller.dispose();
    });

    test('memuat halaman pertama dan menerapkan filter', () async {
      service.pageHandler = (args) async {
        expect(args['page'], 1);
        expect(args['perPage'], 15);
        expect(args['stokId'], 4);
        expect(args['from'], DateTime(2026, 11, 1));
        expect(args['to'], DateTime(2026, 11, 30));
        return PenggunaanOperasionalPageResult(
          items: [usage(1)],
          currentPage: 1,
          lastPage: 2,
          perPage: 15,
          total: 16,
        );
      };

      final success = await controller.loadPenggunaanOperasional(
        stokId: 4,
        from: DateTime(2026, 11, 1, 8),
        to: DateTime(2026, 11, 30, 20),
      );

      expect(success, isTrue);
      expect(controller.items.map((item) => item.id), [1]);
      expect(controller.currentPage, 1);
      expect(controller.lastPage, 2);
      expect(controller.total, 16);
      expect(controller.hasMore, isTrue);
      expect(controller.isLoading, isFalse);
    });

    test('menangani error ketika memuat halaman pertama', () async {
      service.pageHandler = (_) async {
        throw const PenggunaanOperasionalServiceException(
          'Sesi login tidak ditemukan.',
          401,
        );
      };

      final success = await controller.loadPenggunaanOperasional();

      expect(success, isFalse);
      expect(controller.errorMessage, 'Sesi login tidak ditemukan.');
      expect(controller.isLoading, isFalse);
    });

    test('memuat halaman berikutnya dan mencegah ID duplikat', () async {
      service.pageHandler = (args) async {
        if (args['page'] == 1) {
          return PenggunaanOperasionalPageResult(
            items: [usage(1), usage(2)],
            currentPage: 1,
            lastPage: 2,
            perPage: 15,
            total: 3,
          );
        }

        expect(args['page'], 2);
        return PenggunaanOperasionalPageResult(
          items: [usage(2), usage(3)],
          currentPage: 2,
          lastPage: 2,
          perPage: 15,
          total: 3,
        );
      };

      await controller.loadPenggunaanOperasional(stokId: 4);
      final success = await controller.loadMorePenggunaanOperasional();

      expect(success, isTrue);
      expect(controller.items.map((item) => item.id), [1, 2, 3]);
      expect(controller.currentPage, 2);
      expect(controller.hasMore, isFalse);
    });

    test(
      'mengirim penggunaan baru dan memasukkannya ke daftar aktif',
      () async {
        service.createHandler = (args) async {
          expect(args['stokId'], 4);
          expect(args['jumlah'], 1.5);
          expect(args['keterangan'], 'Penyiraman');
          return usage(9, stokId: 4, date: DateTime(2026, 11, 20));
        };
        service.pageHandler = (_) async => PenggunaanOperasionalPageResult(
          items: [usage(1, stokId: 4)],
          currentPage: 1,
          lastPage: 1,
          perPage: 15,
          total: 1,
        );

        await controller.loadPenggunaanOperasional(stokId: 4);
        final created = await controller.createPenggunaanOperasional(
          stokId: 4,
          tanggal: DateTime(2026, 11, 20),
          jumlah: 1.5,
          keterangan: 'Penyiraman',
        );

        expect(created?.id, 9);
        expect(controller.items.map((item) => item.id), [9, 1]);
        expect(controller.total, 2);
        expect(controller.isSubmitting, isFalse);
      },
    );

    test('tidak memasukkan catatan baru di luar filter aktif', () async {
      service.pageHandler = (_) async => PenggunaanOperasionalPageResult(
        items: [usage(1, stokId: 4)],
        currentPage: 1,
        lastPage: 1,
        perPage: 15,
        total: 1,
      );
      service.createHandler = (_) async =>
          usage(2, stokId: 5, date: DateTime(2026, 12, 1));

      await controller.loadPenggunaanOperasional(
        stokId: 4,
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 30),
      );
      final created = await controller.createPenggunaanOperasional(
        stokId: 5,
        tanggal: DateTime(2026, 12, 1),
        jumlah: 2,
      );

      expect(created?.id, 2);
      expect(controller.items.map((item) => item.id), [1]);
      expect(controller.total, 1);
    });

    test('menangani error saat menyimpan penggunaan', () async {
      service.createHandler = (_) async {
        throw const PenggunaanOperasionalServiceException(
          'Stok tidak mencukupi.',
          422,
        );
      };

      final created = await controller.createPenggunaanOperasional(
        stokId: 4,
        tanggal: DateTime(2026, 11, 20),
        jumlah: 2,
      );

      expect(created, isNull);
      expect(controller.submitErrorMessage, 'Stok tidak mencukupi.');
      expect(controller.isSubmitting, isFalse);
    });

    test('clearError menghapus semua pesan error', () async {
      service.pageHandler = (_) async {
        throw const PenggunaanOperasionalServiceException('Gagal memuat.');
      };

      await controller.loadPenggunaanOperasional();
      controller.clearError();

      expect(controller.errorMessage, isNull);
      expect(controller.loadMoreErrorMessage, isNull);
      expect(controller.submitErrorMessage, isNull);
    });
  });
}

class FakePenggunaanOperasionalService extends PenggunaanOperasionalService {
  Future<PenggunaanOperasionalPageResult> Function(Map<String, dynamic> args)?
  pageHandler;
  Future<PenggunaanOperasionalModel> Function(Map<String, dynamic> args)?
  createHandler;

  @override
  Future<PenggunaanOperasionalPageResult> getPenggunaanOperasionalPage({
    int page = 1,
    int perPage = 15,
    int? stokId,
    DateTime? from,
    DateTime? to,
  }) {
    final handler = pageHandler;
    if (handler == null) {
      throw StateError('pageHandler belum diatur.');
    }
    return handler({
      'page': page,
      'perPage': perPage,
      'stokId': stokId,
      'from': from,
      'to': to,
    });
  }

  @override
  Future<PenggunaanOperasionalModel> createPenggunaanOperasional({
    required int stokId,
    required DateTime tanggal,
    required double jumlah,
    String? keterangan,
  }) {
    final handler = createHandler;
    if (handler == null) {
      throw StateError('createHandler belum diatur.');
    }
    return handler({
      'stokId': stokId,
      'tanggal': tanggal,
      'jumlah': jumlah,
      'keterangan': keterangan,
    });
  }

  @override
  void dispose() {}
}

PenggunaanOperasionalModel usage(int id, {int stokId = 4, DateTime? date}) {
  return PenggunaanOperasionalModel(
    id: id,
    userId: 1,
    stokId: stokId,
    tanggal: date ?? DateTime(2026, 11, 20),
    jumlah: 1.25,
  );
}
