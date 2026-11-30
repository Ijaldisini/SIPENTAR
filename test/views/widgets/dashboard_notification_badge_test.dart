import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/views/widgets/dashboard_notification_badge.dart';

void main() {
  Widget buildTestApp({
    required int count,
    required bool hasLoaded,
    VoidCallback? onPressed,
  }) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF6E8649),
        body: Center(
          child: DashboardNotificationBadge(
            count: count,
            hasLoaded: hasLoaded,
            onPressed: onPressed ?? () {},
          ),
        ),
      ),
    );
  }

  group('DashboardNotificationBadge', () {
    testWidgets('tidak menampilkan badge sebelum data berhasil dimuat', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(count: 4, hasLoaded: false));

      expect(find.byKey(DashboardNotificationBadge.badgeKey), findsNothing);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    });

    testWidgets('menampilkan jumlah alert stok setelah data dimuat', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(count: 4, hasLoaded: true));

      expect(find.byKey(DashboardNotificationBadge.badgeKey), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('menyembunyikan badge ketika respons API kosong', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(count: 0, hasLoaded: true));

      expect(find.byKey(DashboardNotificationBadge.badgeKey), findsNothing);
    });

    testWidgets('membatasi label jumlah di atas 99 menjadi 99+', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(count: 120, hasLoaded: true));

      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('menjalankan aksi ketika ikon lonceng ditekan', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        buildTestApp(count: 2, hasLoaded: true, onPressed: () => tapped = true),
      );

      await tester.tap(find.byType(IconButton));
      expect(tapped, isTrue);
    });
  });
}
