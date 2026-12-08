import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BottomNavigation extends StatefulWidget {
  final int currentIndex;

  const BottomNavigation({super.key, required this.currentIndex});

  static const Color primaryColor = Color(0xFF6E8649);
  static const Color darkColor = Color(0xFF26351F);

  static const List<_NavigationItem> _items = [
    _NavigationItem(
      label: 'Beranda',
      icon: Icons.home_outlined,
      route: '/dashboard',
    ),
    _NavigationItem(
      label: 'Keuangan',
      icon: Icons.account_balance_wallet_outlined,
      route: '/keuangan-stok',
    ),
    _NavigationItem(
      label: 'Budidaya',
      icon: Icons.calendar_month_outlined,
      route: '/budidaya',
    ),
    _NavigationItem(
      label: 'Kesehatan',
      icon: Icons.favorite_border_rounded,
      route: '/kesehatan',
    ),
    _NavigationItem(
      label: 'Akun',
      icon: Icons.person_outline_rounded,
      route: '/akun',
    ),
  ];

  @override
  State<BottomNavigation> createState() => _BottomNavigationState();
}

class _BottomNavigationState extends State<BottomNavigation> {
  bool _isNavigating = false;

  Future<void> _navigateToPage(int index) async {
    if (index == widget.currentIndex || _isNavigating || !mounted) return;

    setState(() => _isNavigating = true);

    try {
      await Navigator.of(context).pushNamedAndRemoveUntil(
        BottomNavigation._items[index].route,
        (route) => false,
      );
    } catch (error) {
      // Buka kembali interaksi hanya jika route gagal dibuat.
      if (mounted) {
        setState(() => _isNavigating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    final horizontalMargin = (screenWidth * 0.063).clamp(18.0, 26.0).toDouble();

    final labelFontSize = screenWidth < 350 ? 8.5 : 10.0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(horizontalMargin, 8, horizontalMargin, 10),

        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),

          child: ClipRRect(
            borderRadius: BorderRadius.circular(50),

            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),

              child: Container(
                height: 64,

                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),

                decoration: BoxDecoration(
                  color: const Color(0x1F6E8649),

                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.24),
                      Colors.white.withValues(alpha: 0.08),
                    ],
                  ),

                  borderRadius: BorderRadius.circular(50),

                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                    width: 1,
                  ),
                ),

                child: Row(
                  children: List.generate(BottomNavigation._items.length, (
                    index,
                  ) {
                    final item = BottomNavigation._items[index];
                    final isSelected = widget.currentIndex == index;

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),

                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(25),

                          child: InkWell(
                            borderRadius: BorderRadius.circular(25),

                            onTap: _isNavigating
                                ? null
                                : () => _navigateToPage(index),

                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeInOut,
                              height: 47,

                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.12)
                                    : Colors.transparent,

                                borderRadius: BorderRadius.circular(25),

                                border: isSelected
                                    ? Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.10,
                                        ),
                                        width: 0.5,
                                      )
                                    : null,
                              ),

                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,

                                children: [
                                  Icon(
                                    item.icon,
                                    size: 21,
                                    color: isSelected
                                        ? BottomNavigation.primaryColor
                                        : BottomNavigation.darkColor,
                                  ),

                                  const SizedBox(height: 2),

                                  Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,

                                    style: GoogleFonts.inter(
                                      color: BottomNavigation.darkColor,
                                      fontSize: labelFontSize,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem {
  final String label;
  final IconData icon;
  final String route;

  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.route,
  });
}
