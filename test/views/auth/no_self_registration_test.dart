import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipentar/views/login/login_view.dart';
import 'package:sipentar/views/welcome/welcome_view.dart';

void main() {
  group('No self-registration flow', () {
    testWidgets('Welcome hanya menyediakan akses masuk', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: WelcomeView()));
      await tester.pump();

      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar'), findsNothing);
      expect(
        find.textContaining('Akun baru dibuat oleh Pemilik'),
        findsOneWidget,
      );
    });

    testWidgets('Login tidak menyediakan tautan daftar mandiri', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginView()));
      await tester.pump();

      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Daftar'), findsNothing);
      expect(find.text('Belum punya akun? '), findsNothing);
      expect(
        find.textContaining('Akun baru dibuat oleh Pemilik'),
        findsOneWidget,
      );
    });
  });
}
