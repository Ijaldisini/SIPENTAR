import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sipentar/controllers/notifikasi/notifikasi_controller.dart';
import 'package:sipentar/models/notifikasi/notifikasi_model.dart';
import 'package:sipentar/services/notifikasi/notifikasi_service.dart';
import 'package:sipentar/views/notifikasi/notifikasi_view.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('NotifikasiView', () {
    testWidgets('menampilkan indikator loading saat request pertama berjalan', (
      tester,
    ) async {
      final completer = Completer<List<NotifikasiModel>>();
      final controller = NotifikasiController(
        notifikasiService: _FakeNotifikasiService(
          onGet: () => completer.future,
        ),
      );

      await tester.pumpWidget(_buildApp(controller));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([sampleNotification]);
      await tester.pumpAndSettle();

      expect(find.text('Stok Nutrisi A perlu diperhatikan'), findsOneWidget);
      await _disposeViewAndController(tester, controller);
    });

    testWidgets(
      'menampilkan notifikasi dari API tanpa tanggal atau jam dummy',
      (tester) async {
        final controller = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () => Future.value([sampleNotification]),
          ),
        );

        await tester.pumpWidget(_buildApp(controller));
        await tester.pumpAndSettle();

        expect(find.text('Stok perlu diperhatikan'), findsOneWidget);
        expect(find.text('Stok Nutrisi A perlu diperhatikan'), findsOneWidget);
        expect(
          find.text('Stok Nutrisi A rendah. Sisa: 5.00 liter.'),
          findsOneWidget,
        );
        expect(find.text('Keuangan & Stok • Nutrisi'), findsOneWidget);
        expect(find.text('05 November 2026'), findsNothing);
        expect(find.text('10.00'), findsNothing);
        expect(find.text('Batch 04 perlu perhatian'), findsNothing);

        await tester.tap(find.text('Stok Nutrisi A perlu diperhatikan'));
        await tester.pumpAndSettle();
        expect(find.text('Halaman Keuangan & Stok'), findsOneWidget);

        await _disposeViewAndController(tester, controller);
      },
    );

    testWidgets(
      'menampilkan empty state ketika API mengembalikan array kosong',
      (tester) async {
        final controller = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () => Future.value(const <NotifikasiModel>[]),
          ),
        );

        await tester.pumpWidget(_buildApp(controller));
        await tester.pumpAndSettle();

        expect(
          find.text('Tidak ada stok yang perlu diperhatikan.'),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await _disposeViewAndController(tester, controller);
      },
    );

    testWidgets('menampilkan error awal dan dapat mencoba ulang', (
      tester,
    ) async {
      var requestCount = 0;
      final controller = NotifikasiController(
        notifikasiService: _FakeNotifikasiService(
          onGet: () {
            requestCount++;
            if (requestCount == 1) {
              return Future.error(
                const NotifikasiServiceException(
                  message: 'Server tidak dapat dijangkau.',
                ),
              );
            }
            return Future.value([sampleNotification]);
          },
        ),
      );

      await tester.pumpWidget(_buildApp(controller));
      await tester.pumpAndSettle();

      expect(find.text('Server tidak dapat dijangkau.'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(requestCount, 2);
      expect(find.text('Stok Nutrisi A perlu diperhatikan'), findsOneWidget);
      expect(find.text('Server tidak dapat dijangkau.'), findsNothing);

      await _disposeViewAndController(tester, controller);
    });

    testWidgets('tetap menampilkan data lama ketika refresh gagal', (
      tester,
    ) async {
      var requestCount = 0;
      final controller = NotifikasiController(
        notifikasiService: _FakeNotifikasiService(
          onGet: () {
            requestCount++;
            if (requestCount == 1) {
              return Future.value([sampleNotification]);
            }
            return Future.error(
              const NotifikasiServiceException(
                message: 'Refresh gagal. Periksa koneksi.',
              ),
            );
          },
        ),
      );

      await tester.pumpWidget(_buildApp(controller));
      await tester.pumpAndSettle();
      expect(find.text('Stok Nutrisi A perlu diperhatikan'), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 350),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(requestCount, greaterThanOrEqualTo(2));
      expect(find.text('Stok Nutrisi A perlu diperhatikan'), findsOneWidget);
      expect(find.text('Refresh gagal. Periksa koneksi.'), findsOneWidget);

      await _disposeViewAndController(tester, controller);
    });
  });
}

Widget _buildApp(NotifikasiController controller) {
  return MaterialApp(
    home: NotifikasiView(controller: controller),
    routes: {
      '/keuangan-stok': (_) =>
          const Scaffold(body: Center(child: Text('Halaman Keuangan & Stok'))),
    },
  );
}

Future<void> _disposeViewAndController(
  WidgetTester tester,
  NotifikasiController controller,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  controller.dispose();
}

const sampleNotification = NotifikasiModel(
  id: 7,
  namaBahan: 'Nutrisi A',
  kategori: 'nutrisi',
  jumlahStok: 5,
  batasMinimum: 10,
  message: 'Stok Nutrisi A rendah. Sisa: 5.00 liter.',
);

class _FakeNotifikasiService extends NotifikasiService {
  _FakeNotifikasiService({required this.onGet})
    : super(tokenProvider: _fakeTokenProvider);

  static Future<String?> _fakeTokenProvider() async => 'test-token';

  final Future<List<NotifikasiModel>> Function() onGet;

  @override
  Future<List<NotifikasiModel>> getNotifikasis() => onGet();
}
