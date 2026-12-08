import 'package:flutter/material.dart';

import '../../utils/quantity_formatter.dart';
import '../../controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import '../../models/penggunaan_operasional/penggunaan_operasional_model.dart';

/// Panel riwayat penggunaan stok.
///
/// Judul panel dapat disembunyikan ketika widget dipakai di dalam
/// ExpansionTile agar judul tidak tampil dua kali.
class PenggunaanOperasionalHistoryPanel extends StatelessWidget {
  const PenggunaanOperasionalHistoryPanel({
    super.key,
    required this.controller,
    required this.onRefresh,
    required this.onLoadMore,
    this.showHeader = true,
  });

  final PenggunaanOperasionalController controller;
  final VoidCallback onRefresh;
  final VoidCallback onLoadMore;
  final bool showHeader;

  static const Color _primaryColor = Color(0xFF6E8649);
  static const Color _textColor = Color(0xFF26351F);
  static const Color _mutedColor = Color(0xFF70786B);
  static const Color _softColor = Color(0xFFF1F5E9);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final items = controller.items;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader) ...[
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Riwayat penggunaan stok',
                      style: TextStyle(
                        color: _textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Inter',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang riwayat',
                    onPressed: controller.isLoading ? null : onRefresh,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: _primaryColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],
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
                actionLabel: 'Coba lagi',
                onAction: onRefresh,
              )
            else if (items.isEmpty)
              _buildMessage(
                icon: Icons.history_rounded,
                message: 'Belum ada penggunaan stok yang tercatat.',
              )
            else ...[
              for (final item in items) _buildHistoryItem(item),
              if (controller.loadMoreErrorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _buildMessage(
                    icon: Icons.error_outline_rounded,
                    message: controller.loadMoreErrorMessage!,
                    actionLabel: 'Coba muat lagi',
                    onAction: onLoadMore,
                  ),
                ),
              if (controller.isLoadingMore)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _primaryColor,
                      strokeWidth: 2,
                    ),
                  ),
                )
              else if (controller.hasMore)
                Center(
                  child: TextButton.icon(
                    onPressed: onLoadMore,
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: const Text('Muat riwayat lainnya'),
                    style: TextButton.styleFrom(
                      foregroundColor: _primaryColor,
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildHistoryItem(PenggunaanOperasionalModel item) {
    final stockName = item.stok?.namaBahan ?? 'Stok #${item.stokId}';
    final unit = item.stok?.satuan.trim() ?? '';
    final quantity = QuantityFormatter.format(item.jumlah);
    final date = _formatDate(item.tanggal);
    final person = item.user?.nama;
    final quantityLabel = unit.isEmpty ? quantity : '$quantity $unit';
    final note = item.keterangan?.trim();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _softColor,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: _primaryColor,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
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
                          fontFamily: 'Inter',
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          date,
                          if (person != null && person.trim().isNotEmpty)
                            person,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _mutedColor,
                          fontSize: 10,
                          fontFamily: 'Inter',
                        ),
                      ),
                      if (note != null && note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _mutedColor,
                            fontSize: 10,
                            height: 1.3,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  quantityLabel,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: _primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _softColor,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Icon(icon, color: _mutedColor, size: 24),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _mutedColor,
              fontSize: 11,
              height: 1.35,
              fontFamily: 'Inter',
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 6),
            TextButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
