import 'package:flutter/material.dart';

import '../../controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import '../../models/stok/stok_model.dart';

/// Form untuk mencatat pemakaian stok operasional.
///
/// Controller dibagikan dari halaman Keuangan & Stok agar dapat digunakan
/// kembali saat riwayat penggunaan diintegrasikan.
class PenggunaanOperasionalFormView extends StatefulWidget {
  final PenggunaanOperasionalController controller;
  final List<StokModel> stoks;
  final int? initialStokId;

  const PenggunaanOperasionalFormView({
    super.key,
    required this.controller,
    required this.stoks,
    this.initialStokId,
  });

  @override
  State<PenggunaanOperasionalFormView> createState() =>
      _PenggunaanOperasionalFormViewState();
}

class _PenggunaanOperasionalFormViewState
    extends State<PenggunaanOperasionalFormView> {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color softColor = Color(0xFFF1F5E9);
  static const Color textColor = Color(0xFF26351F);
  static const Color secondaryColor = Color(0xFF70786B);
  static const Color borderColor = Color(0xFFB7C4A5);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _jumlahController = TextEditingController();
  final TextEditingController _keteranganController = TextEditingController();

  int? _selectedStokId;
  late DateTime _selectedDate;

  StokModel? get _selectedStok {
    for (final stok in widget.stoks) {
      if (stok.id == _selectedStokId) return stok;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _selectedDate = DateUtils.dateOnly(DateTime.now());
    _selectedStokId =
        widget.stoks.any((stok) => stok.id == widget.initialStokId)
        ? widget.initialStokId
        : (widget.stoks.isEmpty ? null : widget.stoks.first.id);
    widget.controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _jumlahController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  double? _parseJumlah(String value) {
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _selectDate() async {
    if (widget.controller.isSubmitting) return;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Pilih tanggal penggunaan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: textColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (!mounted || pickedDate == null) return;
    setState(() {
      _selectedDate = DateUtils.dateOnly(pickedDate);
    });
  }

  String? _validateJumlah(String? value) {
    final jumlah = _parseJumlah(value ?? '');
    if (jumlah == null) return 'Jumlah penggunaan harus berupa angka.';
    if (jumlah < 0.01) return 'Jumlah minimal penggunaan adalah 0,01.';

    final stok = _selectedStok;
    if (stok == null) return 'Pilih stok yang akan digunakan.';
    if (jumlah > stok.jumlahStok) {
      return 'Jumlah melebihi stok tersedia (${_formatNumber(stok.jumlahStok)} ${stok.satuan}).';
    }

    return null;
  }

  Future<void> _save() async {
    if (widget.controller.isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final stok = _selectedStok;
    final jumlah = _parseJumlah(_jumlahController.text);
    if (stok == null || jumlah == null) return;

    widget.controller.clearError();
    final created = await widget.controller.createPenggunaanOperasional(
      stokId: stok.id,
      tanggal: _selectedDate,
      jumlah: jumlah,
      keterangan: _keteranganController.text.trim().isEmpty
          ? null
          : _keteranganController.text.trim(),
    );

    if (!mounted) return;
    if (created != null) Navigator.of(context).pop(true);
  }

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF9AA291), fontSize: 12),
      filled: true,
      fillColor: softColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFAE4E3D)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFAE4E3D), width: 1.5),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: textColor,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryColor,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 160,
            child: _buildHeader(context),
          ),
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
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStockField(),
                            const SizedBox(height: 16),
                            _buildAvailableStock(),
                            const SizedBox(height: 16),
                            _buildJumlahField(),
                            const SizedBox(height: 16),
                            _buildDateField(),
                            const SizedBox(height: 16),
                            _buildKeteranganField(),
                            const SizedBox(height: 12),
                            const Text(
                              'Stok akan berkurang otomatis setelah penggunaan berhasil disimpan.',
                              style: TextStyle(
                                color: secondaryColor,
                                fontSize: 11,
                                height: 1.4,
                              ),
                            ),
                            if (widget.controller.submitErrorMessage !=
                                null) ...[
                              const SizedBox(height: 14),
                              _buildErrorMessage(
                                widget.controller.submitErrorMessage!,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  _buildBottomButtons(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: primaryColor,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 28,
        24,
        0,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: widget.controller.isSubmitting
                ? null
                : () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(50),
            child: const Padding(
              padding: EdgeInsets.only(right: 12, top: 4, bottom: 4),
              child: Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'Catat penggunaan',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Pilih stok'),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: _selectedStokId,
          isExpanded: true,
          decoration: _inputDecoration(hintText: 'Pilih bahan yang digunakan'),
          items: widget.stoks.map((stok) {
            return DropdownMenuItem<int>(
              value: stok.id,
              child: Text(
                stok.namaBahan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: textColor, fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: widget.controller.isSubmitting
              ? null
              : (value) {
                  setState(() {
                    _selectedStokId = value;
                  });
                },
          validator: (value) =>
              value == null ? 'Pilih stok yang akan digunakan.' : null,
        ),
      ],
    );
  }

  Widget _buildAvailableStock() {
    final stok = _selectedStok;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, color: primaryColor, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Stok tersedia',
                  style: TextStyle(color: secondaryColor, fontSize: 10),
                ),
                const SizedBox(height: 2),
                Text(
                  stok == null
                      ? 'Belum ada stok dipilih'
                      : '${_formatNumber(stok.jumlahStok)} ${stok.satuan}',
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJumlahField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Jumlah penggunaan'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _jumlahController,
          enabled: !widget.controller.isSubmitting,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: _inputDecoration(hintText: 'Masukkan jumlah penggunaan'),
          style: const TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          validator: _validateJumlah,
        ),
        if (_selectedStok != null) ...[
          const SizedBox(height: 6),
          Text(
            'Satuan: ${_selectedStok!.satuan} • Minimal 0,01',
            style: const TextStyle(color: secondaryColor, fontSize: 10),
          ),
        ],
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Tanggal penggunaan'),
        const SizedBox(height: 8),
        InkWell(
          onTap: widget.controller.isSubmitting ? null : _selectDate,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: softColor,
              border: Border.all(color: borderColor),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  color: primaryColor,
                  size: 19,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _formatDate(_selectedDate),
                    style: const TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: primaryColor,
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKeteranganField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Keterangan (opsional)'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _keteranganController,
          enabled: !widget.controller.isSubmitting,
          maxLength: 255,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: _inputDecoration(
            hintText: 'Tambahkan keterangan penggunaan',
          ),
          style: const TextStyle(color: textColor, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1EF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE7B7B0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFAE4E3D),
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF8C3D32),
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons() {
    final isSubmitting = widget.controller.isSubmitting;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFDFE5D7))),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: const BorderSide(color: borderColor),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: isSubmitting || widget.stoks.isEmpty ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFB8C2AC),
                  minimumSize: const Size.fromHeight(48),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Simpan penggunaan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
