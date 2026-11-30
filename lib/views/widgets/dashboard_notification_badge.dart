import 'package:flutter/material.dart';

/// Tombol notifikasi pada header Dashboard dengan jumlah stok rendah.
///
/// [hasLoaded] membedakan hasil API kosong (jumlah 0) dari kondisi ketika data
/// belum berhasil dimuat. Badge hanya muncul setelah minimal satu pemuatan
/// berhasil dan jumlah item lebih dari nol.
class DashboardNotificationBadge extends StatelessWidget {
  static const Color _primaryColor = Color(0xFF6E8649);
  static const Color _badgeColor = Color(0xFFC65B49);
  static const Key badgeKey = ValueKey<String>('dashboard-notification-badge');

  final int count;
  final bool hasLoaded;
  final VoidCallback onPressed;

  const DashboardNotificationBadge({
    super.key,
    required this.count,
    required this.hasLoaded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final visibleCount = count > 0 && hasLoaded;
    final badgeLabel = count > 99 ? '99+' : count.toString();
    final tooltip = count > 0 && hasLoaded
        ? 'Notifikasi stok: $count item perlu diperhatikan'
        : 'Notifikasi stok';

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      icon: SizedBox(
        width: 34,
        height: 34,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(
              child: Icon(
                Icons.notifications_none_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            if (visibleCount)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  key: badgeKey,
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 1,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _badgeColor,
                    border: Border.all(color: _primaryColor, width: 1.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
