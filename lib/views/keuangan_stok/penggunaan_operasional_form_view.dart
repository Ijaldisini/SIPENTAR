import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/penggunaan_operasional/penggunaan_operasional_controller.dart';
import '../../models/stok/stok_model.dart';

/// Form untuk mencatat penggunaan stok operasional.
///
/// Controller tetap dibagikan dari halaman Keuangan & Stok agar data stok,
/// proses penyimpanan, validasi bisnis, dan riwayat penggunaan tetap terpusat.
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
  static const Color warningColor = Color(0xFF8C5B16);
  static const Color warningBackground = Color(0xFFFFF5DF);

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

  double? get _jumlahPenggunaan => _parseJumlah(_jumlahController.text);

  double get _sisaSetelahPenggunaan {
    final stok = _selectedStok;
    if (stok == null) return 0;
    return stok.jumlahStok - (_jumlahPenggunaan ?? 0);
  }

  bool get _willReachMinimum {
    final stok = _selectedStok;
    final jumlah = _jumlahPenggunaan;
    if (stok == null || jumlah == null || jumlah <= 0) return false;
    return _sisaSetelahPenggunaan <= stok.batasMinimum;
  }

  @override
  void initState() {
    super.initState();

    final requestedStockId = widget.initialStokId;

    _selectedDate = DateUtils.dateOnly(DateTime.now());
    _selectedStokId = widget.stoks.any((stok) => stok.id == requestedStockId)
        ? requestedStockId
        : (widget.stoks.isEmpty ? null : widget.stoks.first.id);

    widget.controller.addListener(_onControllerChanged);
    _jumlahController.addListener(_onQuantityChanged);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _onQuantityChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _jumlahController.removeListener(_onQuantityChanged);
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
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  Future<void> _selectDate() async {
    if (widget.controller.isSubmitting) return;
    FocusScope.of(context).unfocus();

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
      return 'Jumlah melebihi stok tersedia '
          '(${_formatNumber(stok.jumlahStok)} ${stok.satuan}).';
    }

    return null;
  }

  Future<void> _save() async {
    if (widget.controller.isSubmitting) return;
    FocusScope.of(context).unfocus();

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
      hintStyle: const TextStyle(
        color: Color(0xFF9AA291),
        fontSize: 12,
        fontFamily: 'Inter',
      ),
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      constraints: const BoxConstraints(minHeight: 56),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFAE4E3D)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFAE4E3D), width: 1.5),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: textColor,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
      ),
    );
  }

  Widget _buildReadOnlyField({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        Container(
          height: 56,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    );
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
        resizeToAvoidBottomInset: true,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenWidth = constraints.maxWidth;
            final screenHeight = constraints.maxHeight;
            final scale = (screenWidth / 412).clamp(0.85, 1.15).toDouble();
            final horizontalPadding = (24 * scale).clamp(18.0, 28.0).toDouble();
            final panelTop = (104 * scale).clamp(92.0, 120.0).toDouble();
            final topInset = MediaQuery.viewPaddingOf(context).top;
            final isCompact = screenHeight < 740;

            return Stack(
              fit: StackFit.expand,
              children: [
                // Header hijau memenuhi area atas.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: (160 * scale).clamp(140.0, 184.0).toDouble(),
                  child: _buildHeader(
                    context,
                    scale: scale,
                    topInset: topInset,
                  ),
                ),

                // Panel putih dengan overlap sesuai Figma.
                Positioned(
                  top: panelTop,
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
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              28 * scale,
                              horizontalPadding,
                              20,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 600,
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildStockField(),
                                      SizedBox(height: 16 * scale),
                                      _buildDateField(),
                                      SizedBox(height: 16 * scale),
                                      _buildCategoryField(),
                                      SizedBox(height: 16 * scale),
                                      _buildAvailableAndUnitFields(),
                                      SizedBox(height: 16 * scale),
                                      _buildJumlahField(),
                                      SizedBox(height: 16 * scale),
                                      _buildKeteranganField(),
                                      SizedBox(height: 10 * scale),
                                      _buildAutomaticNotice(),
                                      if (widget
                                              .controller
                                              .submitErrorMessage !=
                                          null) ...[
                                        const SizedBox(height: 12),
                                        _buildErrorMessage(
                                          widget.controller.submitErrorMessage!,
                                        ),
                                      ],
                                      if (isCompact)
                                        SizedBox(height: 8 * scale),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        _buildBottomButtons(context),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required double scale,
    required double topInset,
  }) {
    return Container(
      color: primaryColor,
      padding: EdgeInsets.fromLTRB(
        24 * scale,
        topInset + (6 * scale),
        24 * scale,
        0,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InkWell(
              onTap: widget.controller.isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(50),
              child: Padding(
                padding: EdgeInsets.only(
                  right: 10 * scale,
                  top: 4 * scale,
                  bottom: 4 * scale,
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: 24 * scale,
                ),
              ),
            ),
            SizedBox(width: 2 * scale),
            Expanded(
              child: Text(
                'Catat Penggunaan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24 * scale,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  fontFamily: 'Inter',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Nama Stok'),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          initialValue: _selectedStokId,
          isExpanded: true,
          decoration: _inputDecoration(hintText: 'Pilih stok'),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: primaryColor,
            size: 22,
          ),
          items: widget.stoks.map((stok) {
            return DropdownMenuItem<int>(
              value: stok.id,
              child: Text(
                stok.namaBahan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: textColor,
                  fontSize: 14,
                  fontFamily: 'Inter',
                ),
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

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Tanggal transaksi'),
        const SizedBox(height: 8),
        InkWell(
          onTap: widget.controller.isSubmitting ? null : _selectDate,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: borderColor),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _formatDate(_selectedDate),
                    style: const TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'Inter',
                    ),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  color: primaryColor,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryField() {
    final stok = _selectedStok;
    return _buildReadOnlyField(label: 'Kategori', value: stok?.kategori ?? '—');
  }

  Widget _buildAvailableAndUnitFields() {
    final stok = _selectedStok;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildReadOnlyField(
            label: 'Jumlah tersedia',
            value: stok == null ? '—' : _formatNumber(stok.jumlahStok),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildReadOnlyField(
            label: 'Satuan',
            value: stok?.satuan ?? '—',
          ),
        ),
      ],
    );
  }

  Widget _buildJumlahField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Jumlah Penggunaan'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _jumlahController,
          enabled: !widget.controller.isSubmitting,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          textAlignVertical: TextAlignVertical.center,
          decoration: _inputDecoration(hintText: 'Masukkan jumlah penggunaan'),
          style: const TextStyle(
            color: textColor,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            fontFamily: 'Inter',
          ),
          validator: _validateJumlah,
        ),
        if (_selectedStok != null) ...[
          const SizedBox(height: 5),
          Text(
            'Satuan: ${_selectedStok!.satuan} • Minimal 0,01',
            style: const TextStyle(
              color: secondaryColor,
              fontSize: 10,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKeteranganField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Keterangan'),
        const SizedBox(height: 8),
        SizedBox(
          height: 68,
          child: TextFormField(
            controller: _keteranganController,
            enabled: !widget.controller.isSubmitting,
            maxLength: 255,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration:
                _inputDecoration(hintText: 'Tambahkan keterangan penggunaan')
                    .copyWith(
                      counterText: '',
                      alignLabelWithHint: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
            style: const TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAutomaticNotice() {
    final stok = _selectedStok;
    final isWarning = _willReachMinimum;
    final background = isWarning ? warningBackground : softColor;
    final foreground = isWarning ? warningColor : primaryColor;

    String description;
    if (stok == null) {
      description = 'Pilih stok untuk melihat informasi persediaan.';
    } else if (isWarning) {
      description =
          'Sisa stok ${_formatNumber(_sisaSetelahPenggunaan)} '
          '${stok.satuan} akan mencapai atau berada di bawah batas minimum '
          '${_formatNumber(stok.batasMinimum)} ${stok.satuan}.';
    } else {
      description =
          'Peringatan muncul saat jumlah tersedia mencapai atau '
          'di bawah ${_formatNumber(stok.batasMinimum)} ${stok.satuan}.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWarning
                ? Icons.warning_amber_rounded
                : Icons.info_outline_rounded,
            color: foreground,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isWarning
                      ? 'Perhatian stok minimum'
                      : 'Notifikasi stok otomatis',
                  style: TextStyle(
                    color: isWarning ? warningColor : textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: isWarning ? warningColor : secondaryColor,
                    fontSize: 10,
                    height: 1.4,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons(BuildContext context) {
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
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Batal',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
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
                  minimumSize: const Size.fromHeight(50),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Simpan',
                        style: TextStyle(
                          fontSize: 15,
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
