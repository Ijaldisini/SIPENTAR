import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/stok/stok_controller.dart';
import '../../models/stok/stok_model.dart';

class StockFormView extends StatefulWidget {
  final StokController stokController;
  final StokModel? stok;

  const StockFormView({super.key, required this.stokController, this.stok});

  @override
  State<StockFormView> createState() => _StockFormViewState();
}

class _StockFormViewState extends State<StockFormView> {
  static const Color primaryColor = Color(0xFF6E8649);
  static const Color textColor = Color(0xFF26351F);
  static const Color borderColor = Color(0xFFB7C4A5);
  static const Color mutedColor = Color(0xFF70786B);
  static const Color softColor = Color(0xFFF1F5E9);
  static const Color warningColor = Color(0xFF8C5B16);
  static const Color warningBackground = Color(0xFFFFF5DF);

  final List<String> categories = ['Nutrisi', 'Media tanam', 'Benih'];

  final List<String> units = ['Liter', 'Lembar', 'Pak'];

  late final TextEditingController nameController;
  late final TextEditingController quantityController;
  late final TextEditingController minimumController;

  late String selectedCategory;
  late String selectedUnit;

  bool get isEdit => widget.stok != null;

  double get quantityValue => _parseNumber(quantityController.text) ?? 0;
  double get minimumValue => _parseNumber(minimumController.text) ?? 0;

  bool get isBelowMinimum => quantityValue <= minimumValue;

  @override
  void initState() {
    super.initState();

    final stok = widget.stok;

    if (stok != null && !categories.contains(stok.kategori)) {
      categories.add(stok.kategori);
    }

    if (stok != null && !units.contains(stok.satuan)) {
      units.add(stok.satuan);
    }

    nameController = TextEditingController(text: stok?.namaBahan ?? '');

    quantityController = TextEditingController(
      text: stok == null ? '' : _formatNumber(stok.jumlahStok),
    );

    minimumController = TextEditingController(
      text: stok == null ? '' : _formatNumber(stok.batasMinimum),
    );

    selectedCategory = stok?.kategori ?? 'Benih';
    selectedUnit = stok?.satuan ?? units.last;

    widget.stokController.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant StockFormView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.stokController != widget.stokController) {
      oldWidget.stokController.removeListener(_onControllerChanged);
      widget.stokController.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.stokController.removeListener(_onControllerChanged);
    nameController.dispose();
    quantityController.dispose();
    minimumController.dispose();
    super.dispose();
  }

  double? _parseNumber(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);

    if (parsed == null || !parsed.isFinite || parsed < 0) {
      return null;
    }

    return parsed;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value
        .toStringAsFixed(2)
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveStock() async {
    if (widget.stokController.isSubmitting) return;

    final namaBahan = nameController.text.trim();
    final jumlahStok = _parseNumber(quantityController.text);
    final batasMinimum = _parseNumber(minimumController.text);

    if (namaBahan.isEmpty) {
      _showMessage('Nama stok wajib diisi.');
      return;
    }

    if (jumlahStok == null) {
      _showMessage('Jumlah tersedia harus berupa angka nol atau lebih.');
      return;
    }

    if (batasMinimum == null) {
      _showMessage('Batas minimum harus berupa angka nol atau lebih.');
      return;
    }

    widget.stokController.clearError();

    if (isEdit) {
      await widget.stokController.updateStok(
        id: widget.stok!.id,
        namaBahan: namaBahan,
        kategori: selectedCategory,
        satuan: selectedUnit,
        jumlahStok: jumlahStok,
        batasMinimum: batasMinimum,
      );
    } else {
      await widget.stokController.createStok(
        namaBahan: namaBahan,
        kategori: selectedCategory,
        satuan: selectedUnit,
        jumlahStok: jumlahStok,
        batasMinimum: batasMinimum,
      );
    }

    if (!mounted) return;

    final errorMessage = widget.stokController.submitErrorMessage;
    if (errorMessage != null && errorMessage.trim().isNotEmpty) {
      _showMessage(errorMessage);
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarDividerColor: Colors.white,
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
            final fieldHeight = (56 * scale).clamp(52.0, 60.0).toDouble();
            final labelSize = (13 * scale).clamp(12.0, 14.0).toDouble();
            final isShortScreen = screenHeight < 680;

            return Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(child: ColoredBox(color: primaryColor)),

                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: panelTop + 56 * scale,
                  child: _buildHeader(
                    scale: scale,
                    horizontalPadding: horizontalPadding,
                  ),
                ),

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
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              (28 * scale).clamp(22.0, 32.0).toDouble(),
                              horizontalPadding,
                              20 * scale,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 600,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildTextField(
                                      label: 'Nama stok',
                                      controller: nameController,
                                      fieldHeight: fieldHeight,
                                      labelSize: labelSize,
                                      textCapitalization:
                                          TextCapitalization.words,
                                    ),

                                    SizedBox(height: 16 * scale),

                                    _buildDropdownField(
                                      label: 'Kategori',
                                      value: selectedCategory,
                                      items: categories,
                                      fieldHeight: fieldHeight,
                                      labelSize: labelSize,
                                      onChanged: (value) {
                                        if (value == null) return;
                                        setState(() {
                                          selectedCategory = value;
                                        });
                                      },
                                    ),

                                    SizedBox(height: 16 * scale),

                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildTextField(
                                            label: 'Jumlah tersedia',
                                            controller: quantityController,
                                            fieldHeight: fieldHeight,
                                            labelSize: labelSize,
                                            keyboardType:
                                                const TextInputType.numberWithOptions(
                                                  decimal: true,
                                                ),
                                            onChanged: (_) => setState(() {}),
                                          ),
                                        ),
                                        SizedBox(width: 16 * scale),
                                        Expanded(
                                          child: _buildDropdownField(
                                            label: 'Satuan',
                                            value: selectedUnit,
                                            items: units,
                                            fieldHeight: fieldHeight,
                                            labelSize: labelSize,
                                            onChanged: (value) {
                                              if (value == null) return;
                                              setState(() {
                                                selectedUnit = value;
                                              });
                                            },
                                          ),
                                        ),
                                      ],
                                    ),

                                    SizedBox(height: 16 * scale),

                                    _buildTextField(
                                      label: 'Batas minimum stok',
                                      controller: minimumController,
                                      fieldHeight: fieldHeight,
                                      labelSize: labelSize,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      onChanged: (_) => setState(() {}),
                                    ),

                                    SizedBox(height: 16 * scale),

                                    _buildStockNotice(scale: scale),

                                    if (isShortScreen)
                                      SizedBox(height: 8 * scale),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        _buildBottomButtons(
                          horizontalPadding: horizontalPadding,
                          scale: scale,
                        ),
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

  Widget _buildHeader({
    required double scale,
    required double horizontalPadding,
  }) {
    return Container(
      color: primaryColor,
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        6 * scale,
        horizontalPadding,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(50),
              child: Padding(
                padding: EdgeInsets.only(
                  right: 10 * scale,
                  top: 5 * scale,
                  bottom: 5 * scale,
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: 24 * scale,
                ),
              ),
            ),
          ),
          SizedBox(width: 2 * scale),
          Expanded(
            child: Text(
              isEdit ? 'Edit stok' : 'Tambah stok',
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
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required double fieldHeight,
    required double labelSize,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, fontSize: labelSize),
        const SizedBox(height: 8),
        SizedBox(
          height: fieldHeight,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textCapitalization: textCapitalization,
            onChanged: onChanged,
            textAlignVertical: TextAlignVertical.center,
            cursorColor: primaryColor,
            style: const TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              fontFamily: 'Inter',
            ),
            decoration: _inputDecoration(),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required double fieldHeight,
    required double labelSize,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, fontSize: labelSize),
        const SizedBox(height: 8),
        SizedBox(
          height: fieldHeight,
          child: DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: primaryColor,
              size: 23,
            ),
            decoration: _inputDecoration(),
            style: const TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              fontFamily: 'Inter',
            ),
            items: items
                .map(
                  (item) => DropdownMenuItem<String>(
                    value: item,
                    child: Text(
                      item,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String label, {required double fontSize}) {
    return Text(
      label,
      style: TextStyle(
        color: textColor,
        fontSize: fontSize,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: borderColor, width: 1),
        borderRadius: BorderRadius.circular(16),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: primaryColor, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      border: OutlineInputBorder(
        borderSide: const BorderSide(color: borderColor),
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _buildStockNotice({required double scale}) {
    final isLow = isBelowMinimum;
    final unit = selectedUnit.toLowerCase();
    final quantityText = quantityController.text.trim().isEmpty
        ? '0'
        : quantityController.text.trim();
    final minimumText = minimumController.text.trim().isEmpty
        ? '0'
        : minimumController.text.trim();

    final backgroundColor = isLow ? warningBackground : softColor;
    final noticeColor = isLow ? warningColor : primaryColor;

    final title = isLow
        ? 'Stok berada di bawah batas minimum'
        : 'Notifikasi stok otomatis';

    final description = isLow
        ? 'Tersedia $quantityText $unit dari batas minimum '
              '$minimumText $unit. Segera lakukan pengadaan.'
        : 'Peringatan muncul saat jumlah tersedia mencapai atau di bawah '
              '$minimumText $unit.';

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 74 * scale),
      padding: EdgeInsets.all(14 * scale),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: noticeColor,
            size: 20 * scale,
          ),
          SizedBox(width: 12 * scale),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isLow ? noticeColor : textColor,
                    fontSize: 13 * scale,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                  ),
                ),
                SizedBox(height: 4 * scale),
                Text(
                  description,
                  style: TextStyle(
                    color: isLow ? noticeColor : mutedColor,
                    fontSize: 11 * scale,
                    fontWeight: FontWeight.w400,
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

  Widget _buildBottomButtons({
    required double horizontalPadding,
    required double scale,
  }) {
    final isSubmitting = widget.stokController.isSubmitting;
    final buttonHeight = (56 * scale).clamp(50.0, 60.0).toDouble();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          12 * scale,
          horizontalPadding,
          20 * scale,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: buttonHeight,
                    child: OutlinedButton(
                      onPressed: isSubmitting
                          ? null
                          : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryColor,
                        side: const BorderSide(color: primaryColor, width: 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 16 * scale,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10 * scale),
                Expanded(
                  child: SizedBox(
                    height: buttonHeight,
                    child: ElevatedButton(
                      onPressed: isSubmitting ? null : _saveStock,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: primaryColor.withValues(
                          alpha: 0.6,
                        ),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Simpan',
                              style: TextStyle(
                                fontSize: 16 * scale,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Inter',
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
