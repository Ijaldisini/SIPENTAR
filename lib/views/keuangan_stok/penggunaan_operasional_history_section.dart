import 'package:flutter/material.dart';

import '../../controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import '../../models/penggunaan_operasional/penggunaan_operasional_model.dart';
import '../../models/stok/stok_model.dart';

/// Menampilkan riwayat penggunaan stok dari controller yang dibagikan
/// oleh halaman Keuangan & Stok.
class PenggunaanOperasionalHistorySection extends StatelessWidget {
  final PenggunaanOperasionalController controller;
  final List<StokModel> stoks;

  const PenggunaanOperasionalHistorySection({
    super.key,
    required this.controller,
    required this.stoks,
  });

  static const Color _primaryColor = Color(0xFF6E8649);
  static const Color _softColor = Color(0xFFF1F5E9);
  static const Color _textColor = Color(0xFF26351F);
  static const Color _secondaryColor = Color(0xFF70786B);
  static const Color _borderColor = Color(0xFFDFE5D7);

  StokModel? _resolveStock(PenggunaanOperasionalModel item) {
    if (item.stok != null) return item.stok;

    for (final stok in stoks) {
      if (stok.id == item.stokId) return stok;
    }

    return null;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  String _formatDate(DateTime date) {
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

  @override
  Widget build(BuildContext context) {
    final items = controller.items;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF6),
        border: Border.all(color: _borderColor),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Riwayat penggunaan',
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${controller.total} catatan',
                style: const TextStyle(
                  color: _secondaryColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Muat ulang riwayat',
                visualDensity: VisualDensity.compact,
                onPressed: controller.isLoading
                    ? null
                    : () => controller.loadPenggunaanOperasional(),
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: _primaryColor,
                  size: 19,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (controller.isLoading && items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Center(
                child: CircularProgressIndicator(
                  color: _primaryColor,
                  strokeWidth: 2,
                ),
              ),
            )
          else if (controller.errorMessage != null && items.isEmpty)
            _buildMessage(
              icon: Icons.wifi_off_rounded,
              message: controller.errorMessage!,
              action: TextButton(
                onPressed: controller.isLoading
                    ? null
                    : () => controller.loadPenggunaanOperasional(),
                child: const Text('Coba lagi'),
              ),
            )
          else if (items.isEmpty)
            _buildMessage(
              icon: Icons.history_rounded,
              message: 'Belum ada penggunaan stok yang tercatat.',
            )
          else ...[
            ...items.map(_buildHistoryItem),
            if (controller.isLoadingMore)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: _primaryColor,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              )
            else if (controller.hasMore)
              Center(
                child: TextButton(
                  onPressed: () => controller.loadMorePenggunaanOperasional(),
                  child: const Text(
                    'Muat riwayat lainnya',
                    style: TextStyle(
                      color: _primaryColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            if (controller.loadMoreErrorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.loadMoreErrorMessage!,
                        style: const TextStyle(
                          color: Color(0xFFAE4E3D),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: controller.isLoadingMore
                          ? null
                          : () => controller.loadMorePenggunaanOperasional(),
                      child: const Text('Ulangi'),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String message,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(icon, color: _secondaryColor, size: 26),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _secondaryColor, fontSize: 11),
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _buildHistoryItem(PenggunaanOperasionalModel item) {
    final stock = _resolveStock(item);
    final stockName = stock?.namaBahan ?? 'Stok #${item.stokId}';
    final unit = stock?.satuan;
    final userName = item.user?.nama;
    final note = item.keterangan?.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _borderColor),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _softColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.remove_circle_outline_rounded,
              color: _primaryColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stockName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_formatDate(item.tanggal)}'
                  '${userName == null || userName.trim().isEmpty ? '' : ' • $userName'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _secondaryColor, fontSize: 10),
                ),
                if (note != null && note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _secondaryColor,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '-${_formatNumber(item.jumlah)}${unit == null ? '' : ' $unit'}',
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFFAE4E3D),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
