import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'controllers/stok/stok_controller.dart';
import 'views/splash/splash_view.dart';
import 'views/welcome/welcome_view.dart';
import 'views/login/login_view.dart';
import 'views/dashboard/dashboard_view.dart';
import 'views/keuangan_stok/keuangan_stok_view.dart';
import 'views/keuangan_stok/stock_form_view.dart';
import 'views/budidaya/budidaya_view.dart';
import 'views/budidaya/riwayat_budidaya_view.dart';
import 'views/budidaya/tambah_semai_view.dart';
import 'views/budidaya/edit_semai_view.dart';
import 'views/budidaya/edit_rotasi_panen_view.dart';
import 'views/budidaya/tambah_rotasi_panen_view.dart';
import 'views/kesehatan/kesehatan_view.dart';
import 'views/akun/akun_view.dart';
import 'views/notifikasi/notifikasi_view.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final Widget? homeOverride;

  const MyApp({super.key, this.homeOverride});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sipentar',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: GoogleFonts.inter().fontFamily,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: SipentarPageTransitionsBuilder(),
            TargetPlatform.iOS: SipentarPageTransitionsBuilder(),
            TargetPlatform.linux: SipentarPageTransitionsBuilder(),
            TargetPlatform.macOS: SipentarPageTransitionsBuilder(),
            TargetPlatform.windows: SipentarPageTransitionsBuilder(),
            TargetPlatform.fuchsia: SipentarPageTransitionsBuilder(),
          },
        ),
      ),
      routes: {
        '/welcome': (context) => const WelcomeView(),
        '/login': (context) => const LoginView(),
        '/dashboard': (context) => const DashboardView(),
        '/keuangan-stok': (context) => const KeuanganStokView(),
        '/notifikasi': (context) => const NotifikasiView(),
        // Route standalone membuat controller sendiri dan mengurus dispose-nya.
        '/stok/tambah': (context) => const _StandaloneStockFormRoute(),
        '/budidaya': (context) => const BudidayaView(),
        '/budidaya/riwayat': (context) => const RiwayatBudidayaView(),
        '/budidaya/tambah': (context) => const TambahSemaiView(),
        '/panen/tambah': (context) => const TambahRotasiPanenView(),
        '/budidaya/edit': (context) {
          final arguments = ModalRoute.of(context)?.settings.arguments;

          final data = arguments is Map
              ? Map<String, dynamic>.from(arguments)
              : null;

          return EditSemaiView(initialData: data);
        },
        '/panen/edit': (context) {
          final arguments = ModalRoute.of(context)?.settings.arguments;

          final data = arguments is Map
              ? Map<String, dynamic>.from(arguments)
              : null;

          return EditRotasiPanenView(initialData: data);
        },
        '/kesehatan': (context) => const KesehatanView(),
        '/akun': (context) => const AkunView(),
      },
      home: homeOverride ?? const SplashView(),
    );
  }
}

/// Satu transisi yang konsisten untuk seluruh route Material SIPENTAR.
///
/// Fade + pergeseran horizontal yang sangat tipis membuat perpindahan terasa
/// halus tanpa menggeser layout halaman secara mencolok. Durasi route tetap
/// mengikuti MaterialPageRoute (default Flutter sekitar 300 ms).
class SipentarPageTransitionsBuilder extends PageTransitionsBuilder {
  const SipentarPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final slide = Tween<Offset>(
      begin: const Offset(0.012, 0),
      end: Offset.zero,
    ).animate(curved);

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(position: slide, child: child),
    );
  }
}

/// Pembungkus untuk route tambah stok yang dibuka tanpa controller dari parent.
/// Controller hanya hidup selama route ini aktif.
class _StandaloneStockFormRoute extends StatefulWidget {
  const _StandaloneStockFormRoute();

  @override
  State<_StandaloneStockFormRoute> createState() =>
      _StandaloneStockFormRouteState();
}

class _StandaloneStockFormRouteState extends State<_StandaloneStockFormRoute> {
  late final StokController _stokController;

  @override
  void initState() {
    super.initState();
    _stokController = StokController();
  }

  @override
  void dispose() {
    _stokController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StockFormView(stokController: _stokController);
  }
}
