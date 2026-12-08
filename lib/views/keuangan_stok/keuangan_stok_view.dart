import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'stock_form_view.dart';
import 'transaction_form_view.dart';
import 'kalkulasi_hpp_view.dart';
import 'pembagian_kas_view.dart';
import 'laporan_keuangan_view.dart';
import 'penggunaan_operasional_form_view.dart';
import 'penggunaan_operasional_history_panel.dart';
import '../widgets/bottom_navigation.dart';
import '../../controllers/auth/auth_controller.dart';
import '../../controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import '../../core/auth/role_access.dart';
import '../../controllers/stok/stok_controller.dart';
import '../../models/stok/stok_model.dart';
import '../../controllers/transaksi_keuangan/transaksi_keuangan_controller.dart';
import '../../models/transaksi_keuangan/transaksi_keuangan_model.dart';

class KeuanganStokView extends StatefulWidget {
  const KeuanganStokView({super.key});

  @override
  State<KeuanganStokView> createState() => _KeuanganStokViewState();
}

class _KeuanganStokViewState extends State<KeuanganStokView> {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color softColor = Color(0xFFF1F5E9);
  static const Color textColor = Color(0xFF26351F);

  int selectedTab = 0;

  late final AuthController _authController;
  bool _isRoleResolved = false;
  bool _hasAuthenticatedSession = false;
  bool _isOwner = false;
  String? _accessError;

  int selectedStockFilter = 0;

  String stockSearchQuery = '';

  late final StokController _stokController;
  late final TransaksiKeuanganController _transaksiController;
  late final PenggunaanOperasionalController _penggunaanController;

  bool _hasRequestedStocks = false;
  bool _hasRequestedTransactions = false;
  bool _hasRequestedFinancialReport = false;
  bool _hasRequestedPenggunaan = false;

  final Set<int> _deletingStockIds = <int>{};

  List<StokModel> get filteredStockItems {
    return _stokController.stoks.where((item) {
      final matchesSearch = item.namaBahan.toLowerCase().contains(
        stockSearchQuery.toLowerCase().trim(),
      );

      final matchesFilter =
          selectedStockFilter == 0 ||
          (selectedStockFilter == 1 && item.isLow) ||
          (selectedStockFilter == 2 && !item.isLow);

      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  void initState() {
    super.initState();

    _authController = AuthController();

    _stokController = StokController();
    _stokController.addListener(_onStokControllerChanged);

    _transaksiController = TransaksiKeuanganController();
    _transaksiController.addListener(_onTransaksiControllerChanged);

    _penggunaanController = PenggunaanOperasionalController();
    _penggunaanController.addListener(_onPenggunaanControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializePageAccess();
    });
  }

  bool get _canViewFinance =>
      _isRoleResolved && _hasAuthenticatedSession && _isOwner;

  Future<void> _initializePageAccess() async {
    final status = await _authController.restoreSession();
    if (!mounted) return;

    final user = _authController.user;
    final isAuthenticated =
        status == SessionRestoreStatus.authenticated && user != null;
    final role = user?.role;
    final isOwner = isAuthenticated && RoleAccess.canViewFinance(role);
    final isSupportedRole =
        isAuthenticated && (isOwner || role?.trim().toLowerCase() == 'pegawai');

    setState(() {
      _isRoleResolved = true;
      _hasAuthenticatedSession = isSupportedRole;
      _isOwner = isOwner;
      selectedTab = isOwner ? 0 : 1;
      _accessError = isSupportedRole
          ? null
          : (_authController.errorMessage ??
                'Sesi atau hak akses tidak dapat diverifikasi. Silakan masuk kembali.');
    });

    if (!isSupportedRole) return;

    final loadTasks = <Future<void>>[
      _loadStoks(),
      _loadPenggunaanOperasional(),
    ];
    if (_canViewFinance) {
      loadTasks
        ..add(_loadTransaksiKeuangan())
        ..add(_loadLaporanKeuangan());
    }
    await Future.wait(loadTasks);
  }

  Future<void> _retryAccessCheck() async {
    if (!mounted) return;
    setState(() {
      _isRoleResolved = false;
      _hasAuthenticatedSession = false;
      _isOwner = false;
      _accessError = null;
    });
    await _initializePageAccess();
  }

  Widget _buildAccessCheckingState() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 64, horizontal: 16),
      child: Column(
        children: [
          CircularProgressIndicator(color: primaryColor, strokeWidth: 2),
          SizedBox(height: 14),
          Text(
            'Memeriksa hak akses akun...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF70786B), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessDeniedState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: Color(0xFF70786B),
            size: 38,
          ),
          const SizedBox(height: 10),
          Text(
            _accessError ?? 'Akses tidak tersedia. Silakan masuk kembali.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF70786B), fontSize: 12),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _retryAccessCheck,
            child: const Text('Coba lagi'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/login', (route) => false),
            child: const Text('Kembali ke login'),
          ),
        ],
      ),
    );
  }

  void _onStokControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onTransaksiControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onPenggunaanControllerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadTransaksiKeuangan({bool refresh = false}) async {
    if (!_canViewFinance) return;
    if (_transaksiController.isLoading) return;
    if (_hasRequestedTransactions && !refresh) return;

    _hasRequestedTransactions = true;
    final success = await _transaksiController.loadTransaksiKeuangan(
      perPage: 5,
    );

    if (!mounted) return;
    if (!success) _hasRequestedTransactions = false;
  }

  Future<void> _loadMoreTransaksiKeuangan() async {
    if (!_canViewFinance) return;
    await _transaksiController.loadMoreTransaksiKeuangan();
  }

  Future<void> _loadLaporanKeuangan({bool refresh = false}) async {
    if (!_canViewFinance) return;
    if (_transaksiController.isReportLoading) return;
    if (_hasRequestedFinancialReport && !refresh) return;

    _hasRequestedFinancialReport = true;

    final now = DateTime.now();
    final from = DateTime(now.year, now.month, 1);
    final to = DateTime(now.year, now.month + 1, 0);

    final success = await _transaksiController.loadLaporanKeuangan(
      from: from,
      to: to,
    );

    if (!mounted) return;
    if (!success) _hasRequestedFinancialReport = false;
  }

  Future<void> _openTransactionForm({
    TransactionType initialType = TransactionType.income,
  }) async {
    if (!_canViewFinance) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TransactionFormView(
          initialType: initialType,
          controller: _transaksiController,
        ),
      ),
    );

    if (!mounted || saved != true) return;

    _hasRequestedTransactions = false;
    await _loadTransaksiKeuangan(refresh: true);
    await _loadLaporanKeuangan(refresh: true);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil disimpan.')),
      );
  }

  Future<void> _loadPenggunaanOperasional({bool refresh = false}) async {
    if (!_isRoleResolved || !_hasAuthenticatedSession) return;
    if (_penggunaanController.isLoading) return;
    if (_hasRequestedPenggunaan && !refresh) return;

    _hasRequestedPenggunaan = true;
    final success = await _penggunaanController.loadPenggunaanOperasional();

    if (!mounted) return;
    if (!success) _hasRequestedPenggunaan = false;
  }

  Future<void> _loadMorePenggunaanOperasional() async {
    if (!_hasAuthenticatedSession) return;
    await _penggunaanController.loadMorePenggunaanOperasional();
  }

  Future<void> _loadStoks({bool refresh = false}) async {
    if (_stokController.isLoading) return;

    if (_hasRequestedStocks && !refresh) return;

    _hasRequestedStocks = true;

    await _stokController.loadStoks();

    if (!mounted) return;

    if (_stokController.errorMessage != null) {
      _hasRequestedStocks = false;
    }
  }

  @override
  void dispose() {
    _stokController.removeListener(_onStokControllerChanged);
    _stokController.dispose();

    _transaksiController.removeListener(_onTransaksiControllerChanged);
    _transaksiController.dispose();

    _penggunaanController.removeListener(_onPenggunaanControllerChanged);
    _penggunaanController.dispose();
    _authController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        extendBody: true,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final scale = (screenWidth / 412).clamp(0.85, 1.15).toDouble();

            final headerHeight = (160 * scale).clamp(140.0, 184.0).toDouble();
            final panelTop = (136 * scale).clamp(118.0, 158.0).toDouble();
            final horizontalPadding = (24 * scale).clamp(18.0, 28.0).toDouble();

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: headerHeight + 24 * scale,
                  child: _buildHeader(context, scale),
                ),

                Positioned(
                  top: panelTop,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        24 * scale,
                        horizontalPadding,
                        120 * scale,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              children: [
                                if (!_isRoleResolved)
                                  _buildAccessCheckingState()
                                else if (!_hasAuthenticatedSession)
                                  _buildAccessDeniedState()
                                else ...[
                                  if (_isOwner) ...[
                                    _buildTabSelector(),
                                    SizedBox(height: 16 * scale),
                                  ],
                                  if (_canViewFinance && selectedTab == 0)
                                    _buildFinanceContent()
                                  else
                                    _buildStockContent(),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        bottomNavigationBar: const BottomNavigation(currentIndex: 1),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double scale) {
    final topInset = MediaQuery.viewPaddingOf(context).top;

    return Container(
      color: primaryColor,
      padding: EdgeInsets.fromLTRB(
        24 * scale,
        topInset + (16 * scale),
        24 * scale,
        12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOwner ? 'Keuangan & Stok' : 'Manajemen Stok',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 27 * scale,
                    fontWeight: FontWeight.w700,
                    height: 1.20,
                    fontFamily: 'Inter',
                  ),
                ),
                SizedBox(height: 5 * scale),
                Text(
                  _isOwner
                      ? 'Kelola usaha, tumbuh bersama.'
                      : 'Pantau dan kelola persediaan bahan.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.w400,
                    height: 1.40,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12 * scale),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/notifikasi');
                },
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(
                  width: 34 * scale,
                  height: 34 * scale,
                ),
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 23 * scale,
                ),
              ),
              Positioned(
                top: 0,
                right: -1,
                child: Container(
                  width: 7 * scale,
                  height: 7 * scale,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF4D58A),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector() {
    return Container(
      width: double.infinity,
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: _isOwner
            ? [
                _buildTabButton(title: 'Keuangan', index: 0),
                _buildTabButton(title: 'Stok', index: 1),
              ]
            : [_buildTabButton(title: 'Stok', index: 1)],
      ),
    );
  }

  Widget _buildTabButton({required String title, required int index}) {
    final isSelected = selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedTab = index;
          });

          if (index == 1) {
            _loadStoks();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF70776B),
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFinanceContent() {
    return Column(
      children: [
        _buildBalanceCard(),

        const SizedBox(height: 16),

        _buildQuickActions(context),

        const SizedBox(height: 16),

        _buildLowStockAlert(
          onTap: () {
            setState(() {
              selectedTab = 1;
              selectedStockFilter = 1;
            });
            _loadStoks();
          },
        ),

        const SizedBox(height: 16),

        _buildRecentTransactions(),
      ],
    );
  }

  Widget _buildBalanceCard() {
    final report = _transaksiController.laporanKeuangan;
    final now = DateTime.now();
    final monthLabel = '${_getMonthName(now.month)} ${now.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Saldo Kas $monthLabel',
                  style: const TextStyle(
                    color: Color(0xFF70786B),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              if (_transaksiController.isReportLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    color: primaryColor,
                    strokeWidth: 2,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            report == null ? '—' : _formatRupiah(report.selisih),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: textColor,
              fontSize: 32,
              fontWeight: FontWeight.w700,
              height: 1.4,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 10),
          const Divider(color: Color(0xFFDFE5D7), height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildCashInfo(
                  icon: Icons.arrow_downward_rounded,
                  iconColor: primaryColor,
                  label: 'Pemasukan',
                  amount: report == null
                      ? '—'
                      : _formatRupiah(report.totalPemasukan),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildCashInfo(
                  icon: Icons.arrow_upward_rounded,
                  iconColor: const Color(0xFFAE4E3D),
                  label: 'Pengeluaran',
                  amount: report == null
                      ? '—'
                      : _formatRupiah(report.totalPengeluaran),
                ),
              ),
            ],
          ),
          if (_transaksiController.reportErrorMessage != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    _transaksiController.reportErrorMessage!,
                    style: const TextStyle(
                      color: Color(0xFFAE4E3D),
                      fontSize: 11,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _transaksiController.isReportLoading
                      ? null
                      : () => _loadLaporanKeuangan(refresh: true),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _formatRupiah(double value) {
    final rounded = value.abs().round().toString();
    final grouped = rounded.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );
    return '${value < 0 ? '−' : ''}Rp$grouped';
  }

  String _getMonthName(int month) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return months[month - 1];
  }

  Widget _buildCashInfo({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String amount,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: iconColor, size: 21),

        const SizedBox(width: 8),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFF70786B), fontSize: 11),
              ),

              const SizedBox(height: 3),

              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildActionItem(
            icon: Icons.add_rounded,
            label: 'Catat kas',
            onTap: () =>
                _openTransactionForm(initialType: TransactionType.income),
          ),
        ),
        Expanded(
          child: _buildActionItem(
            icon: Icons.calculate_outlined,
            label: 'HPP',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const KalkulasiHppView(),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: _buildActionItem(
            icon: Icons.pie_chart_outline_rounded,
            label: 'Bagi kas',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PembagianKasView(),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: _buildActionItem(
            icon: Icons.chevron_right_rounded,
            label: 'Laporan',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LaporanKeuanganView(),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: softColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: primaryColor, size: 23),
          ),

          const SizedBox(height: 8),

          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLowStockAlert({VoidCallback? onTap}) {
    final lowStockCount = _stokController.stoks
        .where((item) => item.isLow)
        .length;

    final isSafe = lowStockCount == 0;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: isSafe ? const Color(0xFFEAF1E1) : const Color(0xFFFFF5DF),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(
                isSafe
                    ? Icons.check_circle_outline_rounded
                    : Icons.warning_amber_rounded,
                color: isSafe ? primaryColor : const Color(0xFF8C5B16),
                size: 21,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isSafe
                          ? 'Persediaan stok aman'
                          : 'Saatnya isi ulang persediaan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSafe ? primaryColor : const Color(0xFF8C5B16),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      isSafe
                          ? 'Semua barang berada di atas batas minimum.'
                          : '$lowStockCount barang berada di bawah batas minimum.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSafe ? primaryColor : const Color(0xFF8C5B16),
                        fontSize: 9,
                        fontWeight: FontWeight.w400,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: isSafe ? primaryColor : const Color(0xFF8C5B16),
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTransactions() {
    final transactions = _transaksiController.transactions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Transaksi terbaru',
              style: TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Inter',
              ),
            ),
            if (_transaksiController.hasMoreTransactions)
              TextButton(
                onPressed: _transaksiController.isLoadingMore
                    ? null
                    : _loadMoreTransaksiKeuangan,
                child: const Text(
                  'Lihat semua',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (_transaksiController.isLoading && transactions.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 2,
              ),
            ),
          )
        else if (_transaksiController.errorMessage != null &&
            transactions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(
                  _transaksiController.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF70786B),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    _hasRequestedTransactions = false;
                    _loadTransaksiKeuangan(refresh: true);
                  },
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          )
        else if (transactions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(
              child: Text(
                'Belum ada transaksi keuangan.',
                style: TextStyle(color: Color(0xFF70786B), fontSize: 12),
              ),
            ),
          )
        else
          ...transactions.asMap().entries.map((entry) {
            final isLast = entry.key == transactions.length - 1;
            return _buildTransactionItem(
              item: entry.value,
              showDivider: !isLast,
            );
          }),
        if (_transaksiController.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(10),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: primaryColor,
                  strokeWidth: 2,
                ),
              ),
            ),
          ),
        if (_transaksiController.loadMoreErrorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _transaksiController.loadMoreErrorMessage!,
              style: const TextStyle(color: Color(0xFFAE4E3D), fontSize: 11),
            ),
          ),
      ],
    );
  }

  Widget _buildTransactionItem({
    required TransaksiKeuanganModel item,
    required bool showDivider,
  }) {
    final isIncome = item.isPemasukan;
    final iconColor = isIncome ? primaryColor : const Color(0xFFAE4E3D);
    final iconBackground = isIncome ? softColor : const Color(0xFFFBF0EC);
    final title = item.keterangan?.trim().isNotEmpty == true
        ? item.keterangan!.trim()
        : (isIncome ? 'Pemasukan' : 'Pengeluaran');
    final amountPrefix = isIncome ? '+' : '−';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  isIncome
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: iconColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatTransactionDate(item.tanggal)} • '
                      '${isIncome ? 'Pemasukan' : 'Pengeluaran'}',
                      style: const TextStyle(
                        color: Color(0xFF70786B),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$amountPrefix${_formatRupiah(item.jumlah)}',
                    style: TextStyle(
                      color: iconColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(color: Color(0xFFDFE5D7), height: 1),
      ],
    );
  }

  String _formatTransactionDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  Future<void> _openStockForm({StokModel? stok}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            StockFormView(stokController: _stokController, stok: stok),
      ),
    );

    if (!mounted || saved != true) return;

    _hasRequestedStocks = false;
    await _loadStoks(refresh: true);
  }

  Future<void> _openPenggunaanOperasionalForm() async {
    if (_stokController.stoks.isEmpty && !_stokController.isLoading) {
      await _loadStoks(refresh: true);
    }

    if (!mounted) return;

    final stocks = _stokController.stoks;
    if (stocks.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Tambahkan stok terlebih dahulu sebelum mencatat penggunaan.',
            ),
          ),
        );
      return;
    }

    _penggunaanController.clearError();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PenggunaanOperasionalFormView(
          controller: _penggunaanController,
          stoks: stocks,
        ),
      ),
    );

    if (!mounted || saved != true) return;

    _hasRequestedStocks = false;
    _hasRequestedPenggunaan = false;
    await Future.wait([
      _loadStoks(refresh: true),
      _loadPenggunaanOperasional(refresh: true),
    ]);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Penggunaan stok berhasil dicatat.')),
      );
  }

  Future<void> _confirmDeleteStock(StokModel stok) async {
    if (_deletingStockIds.contains(stok.id)) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus stok?'),
          content: Text(
            'Stok "${stok.namaBahan}" akan dihapus. '
            'Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFAE4E3D),
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _deletingStockIds.add(stok.id);
    });

    String? deletionError;

    try {
      _stokController.clearError();
      await _stokController.deleteStok(id: stok.id);
      deletionError = _stokController.submitErrorMessage;
    } catch (error) {
      deletionError = error.toString();
    } finally {
      if (mounted) {
        setState(() {
          _deletingStockIds.remove(stok.id);
        });
      }
    }

    if (!mounted) return;

    if (deletionError != null && deletionError.trim().isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(deletionError),
            backgroundColor: const Color(0xFFAE4E3D),
          ),
        );
      return;
    }

    _hasRequestedStocks = false;
    await _loadStoks(refresh: true);

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Stok berhasil dihapus.')));
  }

  Widget _buildStockContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStockSearchField(),

        const SizedBox(height: 8),

        _buildLowStockAlert(
          onTap: () {
            setState(() {
              selectedStockFilter = 1;
            });
          },
        ),

        const SizedBox(height: 8),

        _buildStockSummary(),

        const SizedBox(height: 8),

        _buildStockFilters(),

        const SizedBox(height: 10),

        _buildStockQuickActions(),

        const SizedBox(height: 10),

        if (_stokController.isLoading && _stokController.stoks.isEmpty)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 2,
              ),
            ),
          )
        else if (_stokController.errorMessage != null &&
            _stokController.stoks.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  color: Color(0xFF70786B),
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  _stokController.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF70786B),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _loadStoks(refresh: true),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          )
        else if (filteredStockItems.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            child: const Column(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  color: Color(0xFF6E8649),
                  size: 32,
                ),
                SizedBox(height: 8),
                Text(
                  'Stok tidak ditemukan',
                  style: TextStyle(color: Color(0xFF70786B), fontSize: 13),
                ),
              ],
            ),
          )
        else
          ...filteredStockItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildStockItem(context, item),
            ),
          ),

        if (_stokController.isLoadingMore)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 2,
              ),
            ),
          )
        else if (_stokController.hasMoreStoks)
          Center(
            child: TextButton(
              onPressed: () => _stokController.loadMoreStoks(),
              child: const Text(
                'Muat stok lainnya',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

        const SizedBox(height: 4),
        Theme(
          data: Theme.of(context).copyWith(
            dividerColor: Colors.transparent,
            splashColor: softColor,
            highlightColor: softColor.withValues(alpha: 0.5),
          ),

          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              initiallyExpanded: false,
              iconColor: primaryColor,
              collapsedIconColor: primaryColor,
              title: const Text(
                'Riwayat penggunaan stok',
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                ),
              ),
              children: [
                PenggunaanOperasionalHistoryPanel(
                  controller: _penggunaanController,
                  onRefresh: () {
                    _hasRequestedPenggunaan = false;
                    _loadPenggunaanOperasional(refresh: true);
                  },
                  onLoadMore: _loadMorePenggunaanOperasional,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStockQuickActions() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 40,
            child: ElevatedButton.icon(
              onPressed: () => _openStockForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Tambah stok',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 40,
            child: ElevatedButton.icon(
              onPressed: _stokController.stoks.isEmpty
                  ? null
                  : _openPenggunaanOperasionalForm,
              icon: const Icon(Icons.remove_circle_outline_rounded, size: 17),
              label: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Catat penggunaan',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFB8C2AC),
                disabledForegroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStockSearchField() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8F3),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: Color(0xFF70786B), size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: TextField(
              onChanged: (value) {
                setState(() {
                  stockSearchQuery = value;
                });
              },
              style: const TextStyle(
                color: textColor,
                fontSize: 12,
                fontFamily: 'Inter',
              ),
              decoration: const InputDecoration(
                hintText: 'Cari nama stok...',
                hintStyle: TextStyle(
                  color: Color(0xFF70786B),
                  fontSize: 12,
                  fontFamily: 'Inter',
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockSummary() {
    final stocks = _stokController.stoks;

    final total = stocks.length;

    final lowStock = stocks.where((item) => item.isLow).length;

    final safeStock = stocks.where((item) => !item.isLow).length;

    return Row(
      children: [
        Expanded(
          child: _buildStockSummaryItem(
            value: total.toString(),
            label: 'Jenis barang',
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: _buildStockSummaryItem(
            value: lowStock.toString(),
            label: 'Stok menipis',
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: _buildStockSummaryItem(
            value: safeStock.toString(),
            label: 'Stok aman',
          ),
        ),
      ],
    );
  }

  Widget _buildStockSummaryItem({
    required String value,
    required String label,
  }) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: textColor,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              height: 1.0,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF70786B),
              fontSize: 9,
              fontWeight: FontWeight.w400,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockFilters() {
    final stocks = _stokController.stoks;

    final total = stocks.length;

    final lowStock = stocks.where((item) => item.isLow).length;

    final safeStock = stocks.where((item) => !item.isLow).length;

    return Row(
      children: [
        Expanded(
          child: _buildStockFilterButton(index: 0, label: 'Semua ($total)'),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _buildStockFilterButton(
            index: 1,
            label: 'Menipis ($lowStock)',
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _buildStockFilterButton(index: 2, label: 'Aman ($safeStock)'),
        ),
      ],
    );
  }

  Widget _buildStockFilterButton({required int index, required String label}) {
    final isSelected = selectedStockFilter == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedStockFilter = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeInOut,
        height: 27,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : softColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: isSelected ? Colors.white : primaryColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStockItem(BuildContext context, StokModel item) {
    final isLowStock = item.isLow;
    final isDeleting = _deletingStockIds.contains(item.id);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDFE5D7), width: 0.9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: softColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: primaryColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaBahan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.kategori}, Batas min. '
                  '${_formatStockNumber(item.batasMinimum)} ${item.satuan}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF70786B),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 78),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '${_formatStockNumber(item.jumlahStok)} ${item.satuan}',
                style: TextStyle(
                  color: isLowStock ? const Color(0xFF8C5B16) : primaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            tooltip: 'Edit stok',
            onPressed: isDeleting ? null : () => _openStockForm(stok: item),
            icon: const Icon(
              Icons.edit_outlined,
              color: Color(0xFF70786B),
              size: 16,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 34),
          ),
          SizedBox(
            width: 28,
            height: 34,
            child: isDeleting
                ? const Padding(
                    padding: EdgeInsets.all(6),
                    child: CircularProgressIndicator(
                      color: Color(0xFFAE4E3D),
                      strokeWidth: 2,
                    ),
                  )
                : IconButton(
                    tooltip: 'Hapus stok',
                    onPressed: () => _confirmDeleteStock(item),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFAE4E3D),
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 34,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _formatStockNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }
}
