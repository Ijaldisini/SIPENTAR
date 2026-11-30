import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/notifikasi/notifikasi_controller.dart';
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
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? NotifikasiController();
    unawaited(_controller.loadNotifikasis());
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryColor,
      body: Stack(
        children: [
          // Header hijau dipertahankan dari desain Notifikasi sebelumnya.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 160,
            child: Container(
              color: primaryColor,
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 28,
                20,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 32,
                    ),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Notifikasi',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Panel putih, radius, padding, dan perilaku scroll tetap mengikuti UI lama.
          Positioned(
            top: 104,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                      child: _buildContent(),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshNotifications() async {
    await _controller.refreshNotifikasis();
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stok perlu diperhatikan',
          style: GoogleFonts.inter(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        if (_controller.isLoading && !_controller.hasLoaded)
          _buildLoadingState()
        else if (_controller.errorMessage != null && !_controller.hasLoaded)
          _buildInitialErrorState(_controller.errorMessage!)
        else if (_controller.isEmpty && _controller.errorMessage != null) ...[
          _buildRefreshErrorBanner(_controller.errorMessage!),
          _buildEmptyState(),
        ] else if (_controller.isEmpty)
          _buildEmptyState()
        else if (_controller.hasNotifications) ...[
          if (_controller.errorMessage != null) ...[
            _buildRefreshErrorBanner(_controller.errorMessage!),
            const SizedBox(height: 8),
          ],
          ..._controller.notifikasis.map(
            (notification) => Padding(
              key: ValueKey('notification-item-${notification.id}'),
              padding: const EdgeInsets.only(bottom: 8),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(15),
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
        borderRadius: BorderRadius.circular(15),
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
              fontSize: 10,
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
                  fontSize: 10,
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            color: primaryColor,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            'Tidak ada stok yang perlu diperhatikan.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: textColor,
              fontSize: 10,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: warningBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: warningColor,
            size: 16,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: warningColor,
                fontSize: 9,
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
              size: 16,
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
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: softColor,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stok ${notification.namaBahan} perlu diperhatikan',
                      style: GoogleFonts.inter(
                        color: textColor,
                        fontSize: 10.5,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.message,
                      style: GoogleFonts.inter(
                        color: mutedColor,
                        fontSize: 9,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Keuangan & Stok • ${_formatCategory(notification.kategori)}',
                      style: GoogleFonts.inter(
                        color: primaryColor,
                        fontSize: 8.5,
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
