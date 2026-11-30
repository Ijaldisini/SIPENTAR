import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sipentar/controllers/notifikasi/notifikasi_controller.dart';
import 'package:sipentar/core/network/api_client.dart';
import 'package:sipentar/models/notifikasi/notifikasi_model.dart';
import 'package:sipentar/services/notifikasi/notifikasi_service.dart';
import 'package:sipentar/views/notifikasi/notifikasi_view.dart';
import 'package:sipentar/views/widgets/dashboard_notification_badge.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Alur regresi Notifikasi SIPENTAR', () {
    testWidgets(
      'badge Dashboard membuka Notifikasi dan kartu membuka Keuangan & Stok',
      (tester) async {
        final dashboardController = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () async => sampleNotifications,
          ),
        );
        final pageController = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () async => sampleNotifications,
          ),
        );

        await dashboardController.loadNotifikasis();
        expect(dashboardController.totalNotifikasi, 2);
        expect(dashboardController.hasLoaded, isTrue);

        await tester.pumpWidget(
          _buildFlowApp(
            dashboardController: dashboardController,
            pageController: pageController,
          ),
        );
        expect(find.text('2'), findsOneWidget);

        await tester.tap(
          find.byTooltip('Notifikasi stok: 2 item perlu diperhatikan'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Notifikasi'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('notification-card-7')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('notification-card-8')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('notification-card-7')));
        await tester.pumpAndSettle();

        expect(find.text('Halaman Keuangan & Stok'), findsOneWidget);

        await _tapCustomBack(tester);
        expect(find.text('Notifikasi'), findsOneWidget);

        await _tapCustomBack(tester);
        expect(find.text('2'), findsOneWidget);

        await _disposeFlow(tester, dashboardController, pageController);
      },
    );

    testWidgets(
      'respons kosong menyembunyikan badge dan menampilkan empty state',
      (tester) async {
        final dashboardController = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () async => const <NotifikasiModel>[],
          ),
        );
        final pageController = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () async => const <NotifikasiModel>[],
          ),
        );

        await dashboardController.loadNotifikasis();
        await tester.pumpWidget(
          _buildFlowApp(
            dashboardController: dashboardController,
            pageController: pageController,
          ),
        );

        expect(find.byKey(DashboardNotificationBadge.badgeKey), findsNothing);
        expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);

        await tester.tap(find.byTooltip('Notifikasi stok'));
        await tester.pumpAndSettle();

        expect(
          find.text('Tidak ada stok yang perlu diperhatikan.'),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await _disposeFlow(tester, dashboardController, pageController);
      },
    );

    testWidgets(
      'badge tidak muncul saat gagal memuat awal dan diperbarui setelah halaman berhasil memuat data',
      (tester) async {
        var dashboardRequestCount = 0;
        final dashboardController = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () {
              dashboardRequestCount++;
              if (dashboardRequestCount == 1) {
                return Future.error(
                  const NotifikasiServiceException(
                    message: 'Server tidak dapat dijangkau.',
                  ),
                );
              }
              return Future.value([sampleNotifications.first]);
            },
          ),
        );
        final pageController = NotifikasiController(
          notifikasiService: _FakeNotifikasiService(
            onGet: () async => [sampleNotifications.first],
          ),
        );

        final firstLoadSucceeded = await dashboardController.loadNotifikasis();
        expect(firstLoadSucceeded, isFalse);
        expect(dashboardController.hasLoaded, isFalse);

        await tester.pumpWidget(
          _buildFlowApp(
            dashboardController: dashboardController,
            pageController: pageController,
          ),
        );
        expect(find.byKey(DashboardNotificationBadge.badgeKey), findsNothing);

        await tester.tap(find.byTooltip('Notifikasi stok'));
        await tester.pumpAndSettle();

        expect(find.text('Stok Nutrisi A perlu diperhatikan'), findsOneWidget);
        expect(pageController.totalNotifikasi, 1);

        await _tapCustomBack(tester);

        expect(find.byKey(DashboardNotificationBadge.badgeKey), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(dashboardRequestCount, greaterThanOrEqualTo(2));

        await _disposeFlow(tester, dashboardController, pageController);
      },
    );
  });
}

Widget _buildFlowApp({
  required NotifikasiController dashboardController,
  required NotifikasiController pageController,
}) {
  return MaterialApp(
    routes: {
      '/notifikasi': (_) => NotifikasiView(controller: pageController),
      '/keuangan-stok': (context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: const Text('Halaman Keuangan & Stok'),
        ),
      ),
    },
    home: Scaffold(
      backgroundColor: const Color(0xFF6E8649),
      body: Builder(
        builder: (context) {
          return Center(
            child: AnimatedBuilder(
              animation: dashboardController,
              builder: (context, _) {
                return DashboardNotificationBadge(
                  count: dashboardController.totalNotifikasi,
                  hasLoaded: dashboardController.hasLoaded,
                  onPressed: () async {
                    await Navigator.pushNamed(context, '/notifikasi');
                    await dashboardController.refreshNotifikasis();
                  },
                );
              },
            ),
          );
        },
      ),
    ),
  );
}

Future<void> _tapCustomBack(WidgetTester tester) async {
  final backButton = find.byIcon(Icons.arrow_back_rounded);
  expect(backButton, findsOneWidget);
  await tester.tap(backButton);
  await tester.pumpAndSettle();
}

Future<void> _disposeFlow(
  WidgetTester tester,
  NotifikasiController dashboardController,
  NotifikasiController pageController,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  dashboardController.dispose();
  pageController.dispose();
}

const sampleNotifications = <NotifikasiModel>[
  NotifikasiModel(
    id: 7,
    namaBahan: 'Nutrisi A',
    kategori: 'nutrisi',
    jumlahStok: 5,
    batasMinimum: 10,
    message: 'Stok Nutrisi A rendah. Sisa: 5.00 liter.',
  ),
  NotifikasiModel(
    id: 8,
    namaBahan: 'Rockwool',
    kategori: 'media_tanam',
    jumlahStok: 8,
    batasMinimum: 10,
    message: 'Stok Rockwool rendah. Sisa: 8.00 lembar.',
  ),
];

class _FakeNotifikasiService extends NotifikasiService {
  _FakeNotifikasiService({required this.onGet})
    : super(
        apiClient: ApiClient(
          client: MockClient((_) async => http.Response('{}', 200)),
        ),
        tokenProvider: _fakeTokenProvider,
      );

  static Future<String?> _fakeTokenProvider() async => 'test-token';

  final Future<List<NotifikasiModel>> Function() onGet;

  @override
  Future<List<NotifikasiModel>> getNotifikasis() => onGet();
}
