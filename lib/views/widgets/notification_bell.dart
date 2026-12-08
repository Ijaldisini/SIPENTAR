import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/notifikasi/notification_read_center.dart';

/// Lonceng notifikasi bersama untuk semua header SIPENTAR.
///
/// Indikator hanya tampil jika ada alert yang belum dibaca. Saat halaman
/// Notifikasi dibuka, alert yang sedang tampil akan ditandai dibaca secara
/// lokal dan indikator langsung hilang di seluruh halaman.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final NotificationReadCenter _center = NotificationReadCenter.instance;
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    unawaited(_center.initialize());
  }

  Future<void> _openNotifications() async {
    if (_isOpening) return;

    setState(() => _isOpening = true);

    try {
      await _center.initialize();
      if (!mounted) return;

      await Navigator.of(context).pushNamed('/notifikasi');
      if (!mounted) return;

      // Deteksi stok baru setelah pengguna kembali dari halaman notifikasi.
      await _center.refresh();
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _center,
      builder: (context, _) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              onPressed: _isOpening ? null : _openNotifications,
              tooltip: _center.hasUnread
                  ? '${_center.unreadCount} notifikasi belum dibaca'
                  : 'Notifikasi',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(
                minWidth: 30,
                minHeight: 30,
              ),
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            if (_center.hasUnread)
              Positioned(
                right: 5,
                top: 4,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF4D58A),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
