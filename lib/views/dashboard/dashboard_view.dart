import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/auth/auth_controller.dart';
import '../../controllers/dashboard/dashboard_controller.dart';
import '../../controllers/notifikasi/notifikasi_controller.dart';
import '../../models/auth/user_model.dart';
import '../widgets/bottom_navigation.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color softColor = Color(0xFFF1F5E9);
  static const Color textColor = Color(0xFF26351F);
  static const Color mutedColor = Color(0xFF70786B);
  static const Color warningColor = Color(0xFF9A641B);
  static const Color warningBackground = Color(0xFFF8E7BD);

  late final AuthController _authController;
  late final DashboardController _dashboardController;
  late final NotifikasiController _notifikasiController;

  bool _isRestoringSession = true;
  String? _sessionError;
  String? _currentRole;

  bool get _isOwner => _currentRole == 'pemilik';

  @override
  void initState() {
    super.initState();

    _authController = AuthController();
    _dashboardController = DashboardController();
    _notifikasiController = NotifikasiController();

    _initializeDashboard();
  }

  Future<void> _initializeDashboard() async {
    if (mounted) {
      setState(() {
        _isRestoringSession = true;
        _sessionError = null;
      });
    }

    try {
      final status = await _authController.restoreSession();

      if (!mounted) return;

      final user = _authController.user;

      if (status != SessionRestoreStatus.authenticated || user == null) {
        setState(() {
          _sessionError =
              _authController.errorMessage ??
              'Sesi pengguna tidak ditemukan. Silakan login kembali.';

          _isRestoringSession = false;
        });

        return;
      }

      _currentRole = user.role.trim().toLowerCase();

      unawaited(_notifikasiController.loadNotifikasis());

      await _dashboardController.loadDashboard(role: _currentRole!);
    } catch (_) {
      if (mounted) {
        setState(() {
          _sessionError = 'Gagal memuat sesi pengguna. Silakan coba lagi.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRestoringSession = false;
        });
      }
    }
  }

  Future<void> _refreshDashboard() async {
    if (_currentRole == null) {
      await _initializeDashboard();
      return;
    }

    await Future.wait<bool>([
      _dashboardController.refreshDashboard(),
      _notifikasiController.refreshNotifikasis(),
    ]);
  }

  Future<void> _openNotifications() async {
    await Navigator.pushNamed(context, '/notifikasi');

    if (!mounted) return;

    await _notifikasiController.refreshNotifikasis();
  }

  @override
  void dispose() {
    _authController.dispose();
    _dashboardController.dispose();
    _notifikasiController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar transparan: header hijau dirender sampai ke belakang
      // area status bar, sama seperti background pada LoginView.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,

        // Konten tetap digambar di belakang navbar Liquid Glass.
        extendBody: true,

        // Jangan bungkus body dengan SafeArea bagian atas.
        // Header sendiri yang memberi ruang untuk status bar.
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final topInset = MediaQuery.viewPaddingOf(context).top;

            final scale = (screenWidth / 412)
                .clamp(0.85, 1.15)
                .toDouble();

            // Tambahkan inset status bar karena body sekarang full-screen.
            final headerHeight = topInset +
                (screenWidth * 0.33).clamp(124.0, 152.0).toDouble();

            final contentPadding = (screenWidth * 0.058)
                .clamp(16.0, 24.0)
                .toDouble();

            return Stack(
              children: [
                // Header hijau meluas ke belakang status bar.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: headerHeight + 24 * scale,
                  child: _buildHeader(context),
                ),

                // Panel putih overlap dengan header dan scroll di belakang
                // navbar agar BackdropFilter dapat menangkap konten ini.
                Positioned(
                  top: headerHeight,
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
                    child: RefreshIndicator(
                      color: primaryColor,
                      onRefresh: _refreshDashboard,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          contentPadding,
                          contentPadding,
                          contentPadding,
                          100,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: SizedBox(
                              width: double.infinity,
                              child: Column(
                                children: [
                                  _buildCultivationCard(),
                                  const SizedBox(height: 12),
                                  _buildFinanceStockCard(),
                                  const SizedBox(height: 12),
                                  _buildHealthCard(),
                                  if (_isOwner) ...[
                                    const SizedBox(height: 12),
                                    _buildEmployeeCard(),
                                  ],
                                ],
                              ),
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

        bottomNavigationBar: const BottomNavigation(currentIndex: 0),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    final scale = (screenWidth / 412).clamp(0.85, 1.15).toDouble();

    final topInset = MediaQuery.viewPaddingOf(context).top;

    return Container(
      color: primaryColor,

      // Posisi teks tetap nyaman di bawah status bar, tetapi warna header
      // hijau tetap memenuhi area status bar seperti pada LoginView.
      padding: EdgeInsets.fromLTRB(
        24 * scale,
        topInset + 12 * scale,
        24 * scale,
        12,
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Lacak budidaya dan\nkesehatan selada.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28 * scale,
                    fontWeight: FontWeight.w800,
                    height: 1.10,
                    fontFamily: 'Inter',
                  ),
                ),

                SizedBox(height: 5 * scale),

                Text(
                  'Pantau budidaya dan kesehatan tanaman.',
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

          AnimatedBuilder(
            animation: _notifikasiController,
            builder: (context, _) {
              final hasNotification = _notifikasiController.totalNotifikasi > 0;

              return IconButton(
                onPressed: _openNotifications,
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(
                  width: 32 * scale,
                  height: 32 * scale,
                ),

                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 25 * scale,
                    ),

                    if (hasNotification)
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
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(20),

        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 24,
            offset: Offset(0, 8),
            spreadRadius: 0,
          ),
        ],
      ),

      child: child,
    );
  }

  Widget _buildCardHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                ),
              ),

              const SizedBox(height: 4),

              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),

        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ],
    );
  }

  Widget _buildCardFooter(String title, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),

      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: primaryColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
            ),

            const Icon(
              Icons.arrow_forward_rounded,
              color: primaryColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCultivationCard() {
    return AnimatedBuilder(
      animation: _dashboardController,

      builder: (context, _) {
        final dashboard = _dashboardController.summary;
        final cultivation = dashboard?.budidaya;
        final mainCultivation = cultivation?.budidayaUtama;

        final isInitialLoading =
            (_isRestoringSession || _dashboardController.isLoading) &&
            dashboard == null;

        String subtitle;

        if (mainCultivation != null) {
          subtitle =
              cultivation?.labelBudidaya ?? 'Budidaya #${mainCultivation.id}';
        } else if (isInitialLoading) {
          subtitle = 'Memuat data budidaya...';
        } else if (_sessionError != null ||
            _dashboardController.errorMessage != null) {
          subtitle = 'Data budidaya belum dapat dimuat';
        } else {
          subtitle = 'Belum ada budidaya berjalan';
        }

        final hssValue = mainCultivation == null
            ? '—'
            : '${mainCultivation.hss} hari';

        final daysToHarvest = dashboard?.hariMenujuPanen;

        final harvestValue = daysToHarvest == null
            ? 'Belum dijadwalkan'
            : daysToHarvest == 0
            ? 'Hari ini'
            : '$daysToHarvest hari';

        return _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCardHeader(
                title: 'Budidaya',
                subtitle: subtitle,
                icon: Icons.eco_outlined,
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildInfoBox(label: 'HSS', value: hssValue),
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: _buildInfoBox(
                      label: 'Panen berikut',
                      value: harvestValue,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (_dashboardController.errorMessage != null &&
                  dashboard == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _refreshDashboard,
                    style: TextButton.styleFrom(
                      foregroundColor: primaryColor,
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 15),
                    label: const Text(
                      'Coba muat ulang',
                      style: TextStyle(fontSize: 10, fontFamily: 'Inter'),
                    ),
                  ),
                )
              else
                _buildCardFooter(
                  'Lihat budidaya & rotasi',
                  onTap: () => Navigator.pushNamed(context, '/budidaya'),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoBox({required String label, required String value}) {
    return Container(
      constraints: const BoxConstraints(minHeight: 58),

      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: primaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Inter',
            ),
          ),

          const SizedBox(height: 4),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceStockCard() {
    return AnimatedBuilder(
      animation: _dashboardController,

      builder: (context, _) {
        final dashboard = _dashboardController.summary;
        final financial = dashboard?.keuangan?.laporan;
        final stock = dashboard?.stok;

        final isInitialLoading =
            (_isRestoringSession || _dashboardController.isLoading) &&
            dashboard == null;

        final hasError =
            _sessionError != null || _dashboardController.errorMessage != null;

        final totalStockTypes = stock?.totalJenisBarang ?? 0;
        final lowStockCount = stock?.totalStokHampirHabis ?? 0;

        final isStockSafe =
            stock != null && totalStockTypes > 0 && lowStockCount == 0;

        String stockStatus;

        if (stock != null) {
          if (totalStockTypes == 0) {
            stockStatus = 'Belum ada data stok';
          } else if (lowStockCount > 0) {
            stockStatus =
                '$lowStockCount dari $totalStockTypes stok di bawah batas minimum';
          } else {
            stockStatus = '$totalStockTypes jenis stok • aman';
          }
        } else if (isInitialLoading) {
          stockStatus = 'Memuat data stok...';
        } else if (hasError) {
          stockStatus = 'Data stok belum dapat dimuat';
        } else {
          stockStatus = 'Data stok belum tersedia';
        }

        final stockStatusColor = isStockSafe ? primaryColor : warningColor;

        final stockStatusBackground = isStockSafe
            ? const Color(0xFFEAF1E1)
            : warningBackground;

        final stockStatusIcon = isStockSafe
            ? Icons.check_circle_outline_rounded
            : Icons.warning_amber_rounded;

        final monthLabel = financial == null
            ? _currentMonthLabel()
            : _monthYearLabel(financial.tanggalMulai);

        return _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCardHeader(
                title: _isOwner ? 'Keuangan & Stok' : 'Manajemen Stok',
                subtitle: _isOwner
                    ? 'Keuangan bulan ini & stok'
                    : 'Stok hari ini',
                icon: _isOwner
                    ? Icons.account_balance_wallet_outlined
                    : Icons.inventory_2_outlined,
              ),

              if (_isOwner) ...[
                const SizedBox(height: 12),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Laba bersih • $monthLabel',
                        style: const TextStyle(
                          color: mutedColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'Inter',
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        financial == null
                            ? '—'
                            : _formatRupiah(financial.totalLabaBersih),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                        ),
                      ),

                      const Divider(height: 18, color: Color(0xFFDFE5D7)),

                      Row(
                        children: [
                          Expanded(
                            child: _FinanceValue(
                              label: 'Pemasukan',
                              value: financial == null
                                  ? '—'
                                  : _formatRupiah(financial.totalPemasukan),
                              icon: Icons.arrow_downward_rounded,
                              iconColor: primaryColor,
                            ),
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: _FinanceValue(
                              label: 'Pengeluaran',
                              value: financial == null
                                  ? '—'
                                  : _formatRupiah(financial.totalPengeluaran),
                              icon: Icons.arrow_upward_rounded,
                              iconColor: const Color(0xFFC65B49),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 10),

              Container(
                width: double.infinity,

                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),

                decoration: BoxDecoration(
                  color: stockStatusBackground,
                  borderRadius: BorderRadius.circular(10),
                ),

                child: Row(
                  children: [
                    Icon(stockStatusIcon, color: stockStatusColor, size: 17),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        stockStatus,
                        style: TextStyle(
                          color: stockStatusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              _buildCardFooter(
                'Lihat detail keuangan & stok',
                onTap: () => Navigator.pushNamed(context, '/keuangan-stok'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHealthCard() {
    return AnimatedBuilder(
      animation: _dashboardController,

      builder: (context, _) {
        final dashboard = _dashboardController.summary;
        final health = dashboard?.kesehatan;

        final isInitialLoading =
            (_isRestoringSession || _dashboardController.isLoading) &&
            dashboard == null;

        final hasError =
            _sessionError != null || _dashboardController.errorMessage != null;

        String subtitle;
        String normalValue;
        String attentionValue;

        if (health != null) {
          subtitle = health.totalPemeriksaan == 0
              ? 'Belum ada pemeriksaan hari ini'
              : '${health.totalPemeriksaan} pemeriksaan hari ini';

          normalValue = '${health.totalNormal} pemeriksaan';
          attentionValue = '${health.totalPerluPantau} pemeriksaan';
        } else if (isInitialLoading) {
          subtitle = 'Memuat ringkasan diagnosis...';
          normalValue = 'Memuat...';
          attentionValue = 'Memuat...';
        } else if (hasError) {
          subtitle = 'Data diagnosis belum dapat dimuat';
          normalValue = '—';
          attentionValue = '—';
        } else {
          subtitle = 'Ringkasan diagnosis belum tersedia';
          normalValue = '—';
          attentionValue = '—';
        }

        return _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCardHeader(
                title: 'Kesehatan selada',
                subtitle: subtitle,
                icon: Icons.monitor_heart_outlined,
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _HealthSummaryItem(
                      label: 'Normal',
                      value: normalValue,
                    ),
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: _HealthSummaryItem(
                      label: 'Perlu pantau',
                      value: attentionValue,
                      warning: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 11),

              _buildCardFooter(
                'Lihat diagnosis AI',
                onTap: () => Navigator.pushNamed(context, '/kesehatan'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmployeeCard() {
    return AnimatedBuilder(
      animation: _dashboardController,

      builder: (context, _) {
        final dashboard = _dashboardController.summary;
        final employees = dashboard?.karyawan;

        final isInitialLoading =
            (_isRestoringSession || _dashboardController.isLoading) &&
            dashboard == null;

        final hasError =
            _sessionError != null || _dashboardController.errorMessage != null;

        final String subtitle;
        final String totalValue;

        if (employees != null) {
          subtitle = employees.totalKaryawan == 0
              ? 'Belum ada akun karyawan'
              : 'Jumlah karyawan tercatat';

          totalValue = employees.totalKaryawan.toString();
        } else if (isInitialLoading) {
          subtitle = 'Memuat data karyawan...';
          totalValue = '—';
        } else if (hasError) {
          subtitle = 'Data karyawan belum dapat dimuat';
          totalValue = '—';
        } else {
          subtitle = 'Data karyawan belum tersedia';
          totalValue = '—';
        }

        final employeePreview =
            employees?.karyawanPreview ?? const <UserModel>[];

        return _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCardHeader(
                title: 'Karyawan',
                subtitle: subtitle,
                icon: Icons.person_add_alt_1_outlined,
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,

                constraints: const BoxConstraints(minHeight: 63),

                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),

                child: Row(
                  children: [
                    Text(
                      totalValue,
                      style: const TextStyle(
                        color: textColor,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),

                    const SizedBox(width: 7),

                    const Text(
                      'orang',
                      style: TextStyle(
                        color: primaryColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Inter',
                      ),
                    ),

                    const Spacer(),

                    if (employeePreview.isNotEmpty)
                      _buildEmployeeAvatars(employeePreview)
                    else
                      const Icon(
                        Icons.groups_rounded,
                        color: primaryColor,
                        size: 35,
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              if (hasError && employees == null)
                _buildCardFooter('Coba muat ulang', onTap: _refreshDashboard)
              else
                _buildCardFooter(
                  'Lihat akun karyawan',
                  onTap: () => Navigator.pushNamed(context, '/akun'),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmployeeAvatars(List<UserModel> employees) {
    final visibleEmployees = employees.take(3).toList(growable: false);

    if (visibleEmployees.isEmpty) {
      return const Icon(Icons.groups_rounded, color: primaryColor, size: 35);
    }

    const avatarColors = [
      Color(0xFFE2EBD6),
      Color(0xFFC9D9B5),
      Color(0xFF6E8649),
    ];

    return SizedBox(
      width: 36.0 + ((visibleEmployees.length - 1) * 28.0),
      height: 36,

      child: Stack(
        children: [
          for (var index = 0; index < visibleEmployees.length; index++)
            Positioned(
              left: index * 28.0,

              child: Tooltip(
                message: visibleEmployees[index].nama,

                child: Container(
                  width: 36,
                  height: 36,
                  padding: const EdgeInsets.all(2),

                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),

                  child: CircleAvatar(
                    backgroundColor: avatarColors[index % avatarColors.length],

                    child: Icon(
                      Icons.person_rounded,
                      color: index == 2 ? Colors.white : primaryColor,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _currentMonthLabel() {
    return _monthYearLabel(DateTime.now());
  }

  String _monthYearLabel(DateTime date) {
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

    return '${months[date.month - 1]} ${date.year}';
  }

  String _formatRupiah(num amount) {
    final roundedAmount = amount.round();
    final isNegative = roundedAmount < 0;
    final digits = roundedAmount.abs().toString();

    final formatted = StringBuffer();

    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        formatted.write('.');
      }

      formatted.write(digits[index]);
    }

    return '${isNegative ? '-' : ''}Rp${formatted.toString()}';
  }
}

class _FinanceValue extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _FinanceValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 17),

        const SizedBox(width: 6),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF70786B),
                  fontSize: 10,
                  fontFamily: 'Inter',
                ),
              ),

              const SizedBox(height: 3),

              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF26351F),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HealthSummaryItem extends StatelessWidget {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color textColor = Color(0xFF26351F);
  static const Color warningColor = Color(0xFF9A641B);
  static const Color warningBackground = Color(0xFFF8E7BD);

  final String label;
  final String value;
  final bool warning;

  const _HealthSummaryItem({
    required this.label,
    required this.value,
    this.warning = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = warning ? warningColor : primaryColor;
    final background = warning ? warningBackground : Colors.white;

    return Container(
      constraints: const BoxConstraints(minHeight: 62),

      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),

      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: warning ? const Color(0xFFFFCC00) : primaryColor,
                  shape: BoxShape.circle,
                ),
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: warning ? warningColor : textColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 11, fontFamily: 'Inter'),
          ),
        ],
      ),
    );
  }
}
