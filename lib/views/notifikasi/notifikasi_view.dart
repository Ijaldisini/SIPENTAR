import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NotifikasiView extends StatefulWidget {
  const NotifikasiView({super.key});

  @override
  State<NotifikasiView> createState() => _NotifikasiViewState();
}

class _NotifikasiViewState extends State<NotifikasiView> {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color softColor = Color(0xFFF1F5E9);
  static const Color textColor = Color(0xFF26351F);
  static const Color mutedColor = Color(0xFF70786B);
  static const Color borderColor = Color(0xFFD5DECB);

  // Dummy notifications mengikuti konten pada desain Figma.
  final List<_SipentarNotification> _todayNotifications = [
    _SipentarNotification(
      title: '2 stok hampir habis',
      description:
          'Nutrisi AB Mix tersisa 2 liter dan rockwool 8 lembar, segera isi ulang.',
      source: 'Keuangan & Stok',
      time: '10.00',
      icon: Icons.inventory_2_outlined,
      destination: '/keuangan-stok',
    ),
    _SipentarNotification(
      title: 'Batch 04 perlu perhatian',
      description: 'Hasil pemeriksaan tersedia, lihat kondisi tanaman.',
      source: 'Kesehatan',
      time: '09.41',
      icon: Icons.favorite_border_rounded,
      destination: '/kesehatan',
    ),
    _SipentarNotification(
      title: 'Panen Batch 03 dalam 4 hari',
      description:
          '24 lubang selada dijadwalkan panen pada 09 November 2026.',
      source: 'Budidaya & Panen',
      time: '08.00',
      icon: Icons.calendar_month_outlined,
      destination: '/budidaya',
    ),
  ];

  final List<_SipentarNotification> _olderNotifications = [
    _SipentarNotification(
      title: 'Pengeluaran berhasil dicatat',
      description:
          'Nutrisi & perawatan sebesar Rp450.000 telah masuk ke catatan kas.',
      source: 'Keuangan',
      time: '04 Nov, 15.30',
      icon: Icons.account_balance_wallet_outlined,
      destination: '/keuangan-stok',
      isUnread: false,
    ),
    _SipentarNotification(
      title: 'Akun karyawan aktif',
      description:
          'Rina Maulida kini dapat mengakses Sipentar sebagai karyawan.',
      source: 'Akun',
      time: '04 Nov, 08.00',
      icon: Icons.groups_2_outlined,
      destination: '/akun',
      isUnread: false,
    ),
  ];

  void _openNotification(_SipentarNotification notification) {
    setState(() {
      notification.isUnread = false;
    });

    Navigator.pushNamed(context, notification.destination);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryColor,
      body: Stack(
        children: [
          // Header hijau di belakang panel konten.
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

          // Panel putih dibuat scrollable agar aman di layar kecil.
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
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hari ini',
                      style: GoogleFonts.inter(
                        color: textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._todayNotifications.map(
                      (notification) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildNotificationCard(notification),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '05 November 2026',
                      style: GoogleFonts.inter(
                        color: textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._olderNotifications.map(
                      (notification) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildNotificationCard(notification),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(_SipentarNotification notification) {
    final isUnread = notification.isUnread;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openNotification(notification),
        borderRadius: BorderRadius.circular(15),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: isUnread ? softColor : Colors.white,
            border: isUnread ? null : Border.all(color: borderColor),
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
                child: Icon(
                  notification.icon,
                  color: primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: GoogleFonts.inter(
                              color: textColor,
                              fontSize: 10.5,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(top: 3),
                            decoration: const BoxDecoration(
                              color: primaryColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      notification.description,
                      style: GoogleFonts.inter(
                        color: mutedColor,
                        fontSize: 9,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${notification.source}, ${notification.time}',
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
}

class _SipentarNotification {
  _SipentarNotification({
    required this.title,
    required this.description,
    required this.source,
    required this.time,
    required this.icon,
    required this.destination,
    this.isUnread = true,
  });

  final String title;
  final String description;
  final String source;
  final String time;
  final IconData icon;
  final String destination;
  bool isUnread;
}
