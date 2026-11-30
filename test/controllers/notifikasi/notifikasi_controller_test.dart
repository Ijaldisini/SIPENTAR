import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/controllers/notifikasi/notifikasi_controller.dart';
import 'package:sipentar/models/notifikasi/notifikasi_model.dart';
import 'package:sipentar/services/notifikasi/notifikasi_service.dart';

void main() {
  group('NotifikasiController', () {
    test('memuat daftar notifikasi dan memperbarui state', () async {
      final service = FakeNotifikasiService()..result = [sampleNotification];
      final controller = NotifikasiController(notifikasiService: service);

      final loaded = await controller.loadNotifikasis();

      expect(loaded, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.hasLoaded, isTrue);
      expect(controller.hasData, isTrue);
      expect(controller.hasNotifications, isTrue);
      expect(controller.totalNotifikasi, 1);
      expect(controller.notifikasis.single.id, 7);
      expect(controller.errorMessage, isNull);
      expect(controller.lastUpdatedAt, isNotNull);

      controller.dispose();
      expect(service.wasDisposed, isTrue);
    });

    test(
      'menandai daftar kosong setelah response sukses tanpa notifikasi',
      () async {
        final controller = NotifikasiController(
          notifikasiService: FakeNotifikasiService(),
        );

        final loaded = await controller.loadNotifikasis();

        expect(loaded, isTrue);
        expect(controller.hasLoaded, isTrue);
        expect(controller.isEmpty, isTrue);
        expect(controller.hasNotifications, isFalse);
        expect(controller.totalNotifikasi, 0);
        expect(controller.errorMessage, isNull);

        controller.dispose();
      },
    );

    test('menampilkan loading selama request masih berlangsung', () async {
      final completer = Completer<List<NotifikasiModel>>();
      final controller = NotifikasiController(
        notifikasiService: FakeNotifikasiService(onGet: () => completer.future),
      );

      final request = controller.loadNotifikasis();

      expect(controller.isLoading, isTrue);
      expect(controller.errorMessage, isNull);

      completer.complete([sampleNotification]);
      expect(await request, isTrue);
      expect(controller.isLoading, isFalse);

      controller.dispose();
    });

    test(
      'mengabaikan pemanggilan kedua saat request pertama berjalan',
      () async {
        final completer = Completer<List<NotifikasiModel>>();
        var requestCount = 0;
        final service = FakeNotifikasiService(
          onGet: () {
            requestCount++;
            return completer.future;
          },
        );
        final controller = NotifikasiController(notifikasiService: service);

        final firstRequest = controller.loadNotifikasis();
        final secondRequest = await controller.loadNotifikasis();

        expect(secondRequest, isFalse);
        expect(requestCount, 1);

        completer.complete([sampleNotification]);
        expect(await firstRequest, isTrue);

        controller.dispose();
      },
    );

    test('menggunakan pesan dari NotifikasiServiceException', () async {
      final controller = NotifikasiController(
        notifikasiService: FakeNotifikasiService(
          onGet: () => Future.error(
            const NotifikasiServiceException(
              message: 'Sesi login tidak ditemukan.',
              statusCode: 401,
            ),
          ),
        ),
      );

      final loaded = await controller.loadNotifikasis();

      expect(loaded, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, 'Sesi login tidak ditemukan.');
      expect(controller.hasLoaded, isFalse);

      controller.dispose();
    });

    test('menangani timeout dengan pesan yang dapat ditampilkan', () async {
      final controller = NotifikasiController(
        notifikasiService: FakeNotifikasiService(
          onGet: () => Future.error(TimeoutException('timeout')),
        ),
      );

      final loaded = await controller.loadNotifikasis();

      expect(loaded, isFalse);
      expect(
        controller.errorMessage,
        'Koneksi ke server timeout. Silakan coba lagi.',
      );

      controller.dispose();
    });

    test('mempertahankan data sebelumnya ketika refresh gagal', () async {
      var callCount = 0;
      final service = FakeNotifikasiService(
        onGet: () {
          callCount++;
          if (callCount == 1) {
            return Future.value([sampleNotification]);
          }
          return Future.error(
            const NotifikasiServiceException(message: 'Server sedang sibuk.'),
          );
        },
      );
      final controller = NotifikasiController(notifikasiService: service);

      expect(await controller.loadNotifikasis(), isTrue);
      expect(await controller.refreshNotifikasis(), isFalse);

      expect(controller.hasLoaded, isTrue);
      expect(controller.notifikasis.single.id, 7);
      expect(controller.errorMessage, 'Server sedang sibuk.');
      expect(controller.isLoading, isFalse);

      controller.dispose();
    });

    test('reset mengabaikan hasil request lama', () async {
      final completer = Completer<List<NotifikasiModel>>();
      final controller = NotifikasiController(
        notifikasiService: FakeNotifikasiService(onGet: () => completer.future),
      );

      final request = controller.loadNotifikasis();
      controller.reset();
      completer.complete([sampleNotification]);

      expect(await request, isFalse);
      expect(controller.hasLoaded, isFalse);
      expect(controller.notifikasis, isEmpty);
      expect(controller.isLoading, isFalse);
      expect(controller.lastUpdatedAt, isNull);

      controller.dispose();
    });

    test(
      'clearError menghapus pesan error tanpa menghapus data terakhir',
      () async {
        var callCount = 0;
        final service = FakeNotifikasiService(
          onGet: () {
            callCount++;
            if (callCount == 1) {
              return Future.value([sampleNotification]);
            }
            return Future.error(
              const NotifikasiServiceException(message: 'Server sedang sibuk.'),
            );
          },
        );
        final controller = NotifikasiController(notifikasiService: service);

        await controller.loadNotifikasis();
        await controller.refreshNotifikasis();
        expect(controller.errorMessage, 'Server sedang sibuk.');

        controller.clearError();

        expect(controller.notifikasis.single.id, 7);
        expect(controller.errorMessage, isNull);
        expect(controller.hasLoaded, isTrue);

        controller.dispose();
      },
    );
  });
}

const sampleNotification = NotifikasiModel(
  id: 7,
  namaBahan: 'Nutrisi A',
  kategori: 'nutrisi',
  jumlahStok: 5,
  batasMinimum: 10,
  message: 'Stok Nutrisi A rendah. Sisa: 5.00 liter.',
);

class FakeNotifikasiService extends NotifikasiService {
  FakeNotifikasiService({this.onGet})
    : super(tokenProvider: _fakeTokenProvider);

  static Future<String?> _fakeTokenProvider() async => 'test-token';

  final Future<List<NotifikasiModel>> Function()? onGet;
  List<NotifikasiModel> result = const [];
  bool wasDisposed = false;

  @override
  Future<List<NotifikasiModel>> getNotifikasis() {
    return onGet?.call() ?? Future.value(result);
  }

  @override
  void dispose() {
    wasDisposed = true;
    super.dispose();
  }
}
