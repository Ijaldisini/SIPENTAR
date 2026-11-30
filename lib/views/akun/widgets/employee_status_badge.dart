import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EmployeeStatusBadge extends StatelessWidget {
  const EmployeeStatusBadge({
    super.key,
    required this.isActive,
    this.compact = false,
  });

  final bool isActive;
  final bool compact;

  static const Color _activeBackground = Color(0xFFEAF1E3);
  static const Color _activeForeground = Color(0xFF526D37);
  static const Color _inactiveBackground = Color(0xFFFFEFED);
  static const Color _inactiveForeground = Color(0xFFAB3D32);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 11,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: isActive ? _activeBackground : _inactiveBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        maxLines: 1,
        style: GoogleFonts.inter(
          color: isActive ? _activeForeground : _inactiveForeground,
          fontSize: compact ? 9 : 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
