import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/notifikasi/notifikasi_controller.dart';
import '../../controllers/notifikasi/notification_read_center.dart';
import '../../models/notifikasi/notifikasi_model.dart';

class NotifikasiView extends StatefulWidget {
  /// Controller opsional untuk pengujian atau penggunaan dari parent.
  /// Jika tidak diberikan, View membuat dan mengelola controller sendiri.
  final NotifikasiController? controller;

  const NotifikasiView({super.key, this.controller});

  @override
  State<NotifikasiView> createState() => _NotifikasiViewState();
}

class _NotifikasiViewState extends State<NotifikasiView> {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color softColor = Color(0xFFF1F5E9);
  static const Color textColor = Color(0xFF26351F);
  static const Color mutedColor = Color(0xFF70786B);
  static const Color borderColor = Color(0xFFD5DECB);
  static const Color warningColor = Color(0xFF9A641B);
  static const Color warningBackground = Color(0xFFF8E7BD);

  late final NotifikasiController _controller;
  late final bool _usesSharedCenter;
  NotificationReadCenter? _readCenter;

  @override
  void initState() {
    super.initState();
    _usesSharedCenter = widget.controller == null;
    if (_usesSharedCenter) {
      _readCenter = NotificationReadCenter.instance;
      _controller = _readCenter!.controller;
      unawaited(_loadAndMarkVisibleAsRead());
    } else {
      _controller = widget.controller!;
      unawaited(_controller.loadNotifikasis());
    }
  }

  Future<void> _loadAndMarkVisibleAsRead() async {
    final center = _readCenter;
    if (center == null) return;

    await center.initialize();
    if (!mounted) return;

    await center.markAllAsRead();
  }

  @override
  void dispose() {
    // Controller bersama dikelola oleh NotificationReadCenter.
    // Controller yang diinjeksi juga tetap menjadi tanggung jawab parent.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: primaryColor,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = (constraints.maxWidth * 0.058)
                .clamp(18.0, 24.0)
                .toDouble();

            return Stack(
              children: [
                // Lapisan hijau dibuat paling belakang.
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 160,
                  child: ColoredBox(color: primaryColor),
                ),

                // Panel putih harus dirender SETELAH background hijau.
                // Dengan urutan ini, panel menutupi bagian bawah header
                // dan sudut atasnya tetap terlihat membulat seperti Figma.
                Positioned(
                  top: 104,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                    ),
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return RefreshIndicator(
                          color: primaryColor,
                          onRefresh: _refreshNotifications,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              16,
                              horizontalPadding,
                              28,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 620,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: _buildContent(),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Hanya isi header yang ditaruh di depan panel.
                // Container ini transparan, jadi tidak menutupi panel putih.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 104,
                  child: _buildHeader(context),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 28,
        24,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            tooltip: 'Kembali',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 30,
              minHeight: 30,
            ),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              'Notifikasi',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshNotifications() async {
    final center = _readCenter;
    if (_usesSharedCenter && center != null) {
      await center.refresh();
      if (mounted) {
        await center.markAllAsRead();
      }
      return;
    }

    await _controller.refreshNotifikasis();
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hari ini',
          style: GoogleFonts.inter(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (_controller.isLoading && !_controller.hasLoaded)
          _buildLoadingState()
        else if (_controller.errorMessage != null && !_controller.hasLoaded)
          _buildInitialErrorState(_controller.errorMessage!)
        else if (_controller.isEmpty && _controller.errorMessage != null) ...[
          _buildRefreshErrorBanner(_controller.errorMessage!),
          const SizedBox(height: 10),
          _buildEmptyState(),
        ] else if (_controller.isEmpty)
          _buildEmptyState()
        else if (_controller.hasNotifications) ...[
          if (_controller.errorMessage != null) ...[
            _buildRefreshErrorBanner(_controller.errorMessage!),
            const SizedBox(height: 10),
          ],
          ..._controller.notifikasis.map(
            (notification) => Padding(
              key: ValueKey('notification-item-${notification.id}'),
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildNotificationCard(notification),
            ),
          ),
        ] else
          _buildLoadingState(),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: primaryColor,
            strokeWidth: 2.5,
          ),
        ),
      ),
    );
  }

  Widget _buildInitialErrorState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: softColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_off_rounded, color: warningColor, size: 24),
          const SizedBox(height: 8),
          Text(
            message,
            style: GoogleFonts.inter(
              color: textColor,
              fontSize: 11,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => unawaited(_controller.loadNotifikasis()),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(
                'Coba lagi',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(foregroundColor: primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            color: primaryColor,
            size: 30,
          ),
          const SizedBox(height: 9),
          Text(
            'Tidak ada stok yang perlu diperhatikan.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: textColor,
              fontSize: 11,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRefreshErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        color: warningBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: warningColor,
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: warningColor,
                fontSize: 10,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Coba muat ulang',
            onPressed: () => unawaited(_controller.refreshNotifikasis()),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 24),
            icon: const Icon(
              Icons.refresh_rounded,
              color: warningColor,
              size: 17,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(NotifikasiModel notification) {
    return Material(
      key: ValueKey('notification-card-${notification.id}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, '/keuangan-stok'),
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: softColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: primaryColor,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stok ${notification.namaBahan} perlu diperhatikan',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: textColor,
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: mutedColor,
                        fontSize: 10.5,
                        height: 1.4,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Keuangan & Stok • ${_formatCategory(notification.kategori)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: primaryColor,
                        fontSize: 9.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatCategory(String value) {
    final category = value.trim();
    if (category.isEmpty) return 'Stok';
    return '${category[0].toUpperCase()}${category.substring(1)}';
  }
}
