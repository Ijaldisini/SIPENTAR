import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/views/widgets/bottom_navigation.dart';

void main() {
  testWidgets('menu navigasi bersama menampilkan Stok, bukan Keuangan', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(bottomNavigationBar: BottomNavigation(currentIndex: 1)),
      ),
    );

    expect(find.text('Stok'), findsOneWidget);
    expect(find.text('Keuangan'), findsNothing);
  });
}
