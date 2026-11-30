import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../models/notifikasi/notifikasi_model.dart';
import '../../services/notifikasi/notifikasi_service.dart';

/// Controller untuk mengelola state notifikasi stok rendah SIPENTAR.
///
/// Controller hanya mengatur state View. Komunikasi HTTP tetap ditangani oleh
/// [NotifikasiService], sedangkan bentuk data mengikuti [NotifikasiModel].
/// Endpoint notifikasi saat ini hanya menyediakan daftar stok rendah; belum
/// tersedia status baca, penghapusan, atau waktu notifikasi dari backend.
class NotifikasiController extends ChangeNotifier {
  final NotifikasiService _notifikasiService;

  NotifikasiController({NotifikasiService? notifikasiService})
    : _notifikasiService = notifikasiService ?? NotifikasiService();

  List<NotifikasiModel> _notifikasis = const [];
  List<NotifikasiModel> get notifikasis => _notifikasis;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _hasLoaded = false;
  bool get hasLoaded => _hasLoaded;

  DateTime? _lastUpdatedAt;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;

  int get totalNotifikasi => _notifikasis.length;
  bool get hasNotifications => _notifikasis.isNotEmpty;
  bool get isEmpty => _hasLoaded && _notifikasis.isEmpty;
  bool get hasData => _hasLoaded;

  bool _isDisposed = false;
  int _requestVersion = 0;

  void _notify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  /// Mengambil daftar notifikasi dari GET /notifikasi.
  ///
  /// Jika pemuatan sedang berlangsung, pemanggilan duplikat diabaikan.
  /// Data terakhir yang berhasil dimuat tetap disimpan apabila refresh gagal,
  /// sehingga View masih dapat menampilkan data sebelumnya bersama pesan error.
  Future<bool> loadNotifikasis() async {
    if (_isDisposed || _isLoading) return false;

    _isLoading = true;
    _errorMessage = null;

    final requestVersion = ++_requestVersion;
    _notify();

    try {
      final result = await _notifikasiService.getNotifikasis();

      if (_isDisposed || requestVersion != _requestVersion) return false;

      _notifikasis = List<NotifikasiModel>.unmodifiable(result);
      _hasLoaded = true;
      _lastUpdatedAt = DateTime.now();
      _errorMessage = null;
      return true;
    } on NotifikasiServiceException catch (error) {
      _setErrorIfCurrent(requestVersion, error.message);
      return false;
    } on TimeoutException {
      _setErrorIfCurrent(
        requestVersion,
        'Koneksi ke server timeout. Silakan coba lagi.',
      );
      return false;
    } on SocketException {
      _setErrorIfCurrent(
        requestVersion,
        'Server tidak dapat dijangkau. Periksa koneksi internet.',
      );
      return false;
    } on http.ClientException {
      _setErrorIfCurrent(
        requestVersion,
        'Tidak dapat terhubung ke server. Periksa jaringan.',
      );
      return false;
    } on FormatException catch (error) {
      _setErrorIfCurrent(requestVersion, error.message);
      return false;
    } catch (_) {
      _setErrorIfCurrent(
        requestVersion,
        'Gagal memuat notifikasi. Silakan coba lagi.',
      );
      return false;
    } finally {
      if (!_isDisposed && requestVersion == _requestVersion) {
        _isLoading = false;
        _notify();
      }
    }
  }

  /// Alias untuk aksi tarik-untuk-memuat-ulang pada View.
  Future<bool> refreshNotifikasis() => loadNotifikasis();

  void _setErrorIfCurrent(int requestVersion, String message) {
    if (_isDisposed || requestVersion != _requestVersion) return;

    _errorMessage = message.trim().isEmpty
        ? 'Gagal memuat notifikasi. Silakan coba lagi.'
        : message;
  }

  /// Menghapus pesan error tanpa menghapus daftar notifikasi terakhir.
  void clearError() {
    _errorMessage = null;
    _notify();
  }

  /// Mengosongkan state dan mengabaikan hasil request yang masih berjalan.
  void reset() {
    _requestVersion++;
    _notifikasis = const [];
    _isLoading = false;
    _errorMessage = null;
    _hasLoaded = false;
    _lastUpdatedAt = null;
    _notify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _requestVersion++;
    _notifikasiService.dispose();
    super.dispose();
  }
}
