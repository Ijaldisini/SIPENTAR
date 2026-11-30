import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../models/penggunaan_operasional/penggunaan_operasional_model.dart';
import '../../services/penggunaan_operasional/penggunaan_operasional_service.dart';

/// Mengelola state riwayat dan pencatatan penggunaan stok operasional.
class PenggunaanOperasionalController extends ChangeNotifier {
  final PenggunaanOperasionalService _service;

  static const int _perPage = 15;

  PenggunaanOperasionalController({PenggunaanOperasionalService? service})
    : _service = service ?? PenggunaanOperasionalService();

  List<PenggunaanOperasionalModel> _items = [];
  List<PenggunaanOperasionalModel> get items => List.unmodifiable(_items);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _loadMoreErrorMessage;
  String? get loadMoreErrorMessage => _loadMoreErrorMessage;

  String? _submitErrorMessage;
  String? get submitErrorMessage => _submitErrorMessage;

  int _currentPage = 1;
  int get currentPage => _currentPage;

  int _lastPage = 1;
  int get lastPage => _lastPage;

  int _total = 0;
  int get total => _total;

  bool get hasMore => _currentPage < _lastPage;

  int? _filterStokId;
  DateTime? _filterFrom;
  DateTime? _filterTo;

  bool _isDisposed = false;

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  /// Memuat halaman pertama dan menerapkan filter yang diberikan.
  Future<bool> loadPenggunaanOperasional({
    int? stokId,
    DateTime? from,
    DateTime? to,
  }) async {
    if (_isLoading) return false;

    _filterStokId = stokId;
    _filterFrom = from == null
        ? null
        : DateTime(from.year, from.month, from.day);
    _filterTo = to == null ? null : DateTime(to.year, to.month, to.day);

    _isLoading = true;
    _errorMessage = null;
    _loadMoreErrorMessage = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _notify();

    try {
      final result = await _service.getPenggunaanOperasionalPage(
        page: 1,
        perPage: _perPage,
        stokId: _filterStokId,
        from: _filterFrom,
        to: _filterTo,
      );

      _items = result.items;
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
      _total = result.total;
      return true;
    } on PenggunaanOperasionalServiceException catch (e) {
      _errorMessage = e.message;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server timeout. Silakan coba lagi.';
    } on http.ClientException {
      _errorMessage =
          'Tidak dapat terhubung ke server. Periksa koneksi internet.';
    } on FormatException catch (e) {
      _errorMessage = e.message;
    } on ArgumentError catch (e) {
      _errorMessage = e.message?.toString() ?? 'Filter penggunaan tidak valid.';
    } catch (_) {
      _errorMessage = 'Gagal mengambil riwayat penggunaan operasional.';
    } finally {
      _isLoading = false;
      _notify();
    }

    return false;
  }

  /// Memuat halaman berikutnya sesuai filter aktif.
  Future<bool> loadMorePenggunaanOperasional() async {
    if (_isLoading || _isLoadingMore || !hasMore) return false;

    _isLoadingMore = true;
    _loadMoreErrorMessage = null;
    _notify();

    try {
      final result = await _service.getPenggunaanOperasionalPage(
        page: _currentPage + 1,
        perPage: _perPage,
        stokId: _filterStokId,
        from: _filterFrom,
        to: _filterTo,
      );

      final existingIds = _items.map((item) => item.id).toSet();
      final newItems = result.items.where(
        (item) => !existingIds.contains(item.id),
      );

      _items = [..._items, ...newItems];
      _currentPage = result.currentPage;
      _lastPage = result.lastPage;
      _total = result.total;
      return true;
    } on PenggunaanOperasionalServiceException catch (e) {
      _loadMoreErrorMessage = e.message;
    } on TimeoutException {
      _loadMoreErrorMessage = 'Koneksi ke server timeout. Silakan coba lagi.';
    } on http.ClientException {
      _loadMoreErrorMessage =
          'Tidak dapat terhubung ke server. Periksa koneksi internet.';
    } on FormatException catch (e) {
      _loadMoreErrorMessage = e.message;
    } catch (_) {
      _loadMoreErrorMessage = 'Gagal memuat riwayat penggunaan berikutnya.';
    } finally {
      _isLoadingMore = false;
      _notify();
    }

    return false;
  }

  /// Mencatat penggunaan stok melalui endpoint POST backend.
  ///
  /// Pengurangan stok dilakukan backend. Setelah berhasil, catatan baru
  /// ditambahkan ke daftar lokal hanya jika sesuai filter yang sedang aktif.
  Future<PenggunaanOperasionalModel?> createPenggunaanOperasional({
    required int stokId,
    required DateTime tanggal,
    required double jumlah,
    String? keterangan,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _submitErrorMessage = null;
    _notify();

    try {
      final created = await _service.createPenggunaanOperasional(
        stokId: stokId,
        tanggal: tanggal,
        jumlah: jumlah,
        keterangan: keterangan,
      );

      if (_matchesActiveFilters(created)) {
        _items = [created, ..._items.where((item) => item.id != created.id)];
        _total++;
        _lastPage = _total == 0 ? 1 : (_total / _perPage).ceil();
      }

      return created;
    } on PenggunaanOperasionalServiceException catch (e) {
      _submitErrorMessage = e.message;
    } on TimeoutException {
      _submitErrorMessage = 'Koneksi ke server timeout. Silakan coba lagi.';
    } on http.ClientException {
      _submitErrorMessage =
          'Tidak dapat terhubung ke server. Periksa koneksi internet.';
    } on FormatException catch (e) {
      _submitErrorMessage = e.message;
    } on ArgumentError catch (e) {
      _submitErrorMessage =
          e.message?.toString() ?? 'Data penggunaan tidak valid.';
    } catch (_) {
      _submitErrorMessage = 'Gagal mencatat penggunaan operasional.';
    } finally {
      _isSubmitting = false;
      _notify();
    }

    return null;
  }

  bool _matchesActiveFilters(PenggunaanOperasionalModel item) {
    if (_filterStokId != null && item.stokId != _filterStokId) return false;

    final itemDate = DateTime(
      item.tanggal.year,
      item.tanggal.month,
      item.tanggal.day,
    );

    if (_filterFrom != null && itemDate.isBefore(_filterFrom!)) return false;
    if (_filterTo != null && itemDate.isAfter(_filterTo!)) return false;

    return true;
  }

  void clearError() {
    _errorMessage = null;
    _loadMoreErrorMessage = null;
    _submitErrorMessage = null;
    _notify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _service.dispose();
    super.dispose();
  }
}
