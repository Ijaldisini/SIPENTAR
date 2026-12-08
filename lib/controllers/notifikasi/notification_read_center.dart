import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/storage/token_storage.dart';
import '../../models/notifikasi/notifikasi_model.dart';
import 'notifikasi_controller.dart';

/// Menyimpan status "sudah dibaca" notifikasi di sisi frontend.
///
/// Endpoint GET /notifikasi saat ini belum memiliki status baca. Karena itu,
/// status baca disimpan lokal per token akun menggunakan FlutterSecureStorage.
/// Jika isi alert stok berubah, fingerprint berubah dan alert dianggap baru.
class NotificationReadCenter extends ChangeNotifier {
  NotificationReadCenter._() {
    controller = NotifikasiController();
    controller.addListener(_onControllerChanged);
  }

  static final NotificationReadCenter instance = NotificationReadCenter._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const int _maxStoredReadItems = 500;

  late final NotifikasiController controller;

  final Set<String> _readFingerprints = <String>{};

  String? _storageKey;
  Future<void>? _initializing;
  bool _isDisposed = false;

  int get unreadCount => controller.notifikasis
      .where((item) => !_readFingerprints.contains(_fingerprint(item)))
      .length;

  bool get hasUnread => unreadCount > 0;

  void _onControllerChanged() {
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  /// Inisialisasi satu kali per sesi akun dan mengambil data notifikasi.
  /// Pemanggilan bersamaan digabung agar tidak membuat request duplikat.
  Future<void> initialize({bool forceRefresh = false}) {
    final pending = _initializing;
    if (pending != null) return pending;

    late final Future<void> task;
    task = _initializeInternal(forceRefresh: forceRefresh).whenComplete(() {
      if (identical(_initializing, task)) {
        _initializing = null;
      }
    });

    _initializing = task;
    return task;
  }

  Future<void> _initializeInternal({required bool forceRefresh}) async {
    final token = await TokenStorage.getToken();

    if (token == null || token.trim().isEmpty) {
      if (_storageKey != null || controller.hasLoaded) {
        _storageKey = null;
        _readFingerprints.clear();
        controller.reset();
      }
      _notify();
      return;
    }

    final nextStorageKey = _makeStorageKey(token.trim());
    final accountChanged = nextStorageKey != _storageKey;

    if (accountChanged) {
      _storageKey = nextStorageKey;
      _readFingerprints.clear();

      try {
        final saved = await _storage.read(key: nextStorageKey);
        if (saved != null && saved.isNotEmpty) {
          final decoded = jsonDecode(saved);
          if (decoded is List) {
            _readFingerprints.addAll(
              decoded.whereType<String>(),
            );
          }
        }
      } catch (_) {
        // Jika data lokal rusak/tidak bisa dibaca, perlakukan alert sebagai
        // belum dibaca. Data dari backend tetap dapat dimuat seperti biasa.
        _readFingerprints.clear();
      }

      // Hapus cache akun sebelumnya agar tidak tercampur saat akun berganti.
      controller.reset();
    }

    if (accountChanged || forceRefresh || !controller.hasLoaded) {
      await controller.loadNotifikasis();
    }

    _notify();
  }

  /// Refresh alert dari server. Alert baru yang belum ada di daftar baca
  /// akan kembali menampilkan indikator pada lonceng.
  Future<void> refresh() async {
    await initialize();
    if (_storageKey == null) return;

    if (!controller.isLoading) {
      await controller.loadNotifikasis();
    }
    _notify();
  }

  /// Menandai semua alert yang sedang ditampilkan sebagai sudah dibaca.
  /// Dipanggil otomatis ketika halaman Notifikasi dibuka atau di-refresh.
  Future<void> markAllAsRead() async {
    await initialize();
    if (_storageKey == null || !controller.hasLoaded) return;

    var changed = false;
    for (final item in controller.notifikasis) {
      changed = _readFingerprints.add(_fingerprint(item)) || changed;
    }

    if (!changed) return;

    // Batasi ukuran penyimpanan lokal agar tidak terus membesar.
    if (_readFingerprints.length > _maxStoredReadItems) {
      final retained = _readFingerprints.toList().reversed
          .take(_maxStoredReadItems)
          .toList()
          .reversed
          .toSet();
      _readFingerprints
        ..clear()
        ..addAll(retained);
    }

    await _persistReadState();
    _notify();
  }

  Future<void> _persistReadState() async {
    final key = _storageKey;
    if (key == null) return;

    try {
      await _storage.write(
        key: key,
        value: jsonEncode(_readFingerprints.toList()),
      );
    } catch (_) {
      // Status baca tetap aktif dalam sesi saat ini walaupun secure storage
      // gagal menulis. Tidak mengganggu tampilan atau alur API.
    }
  }

  String _fingerprint(NotifikasiModel item) {
    // ID stok saja tidak cukup untuk mendeteksi alert baru ketika jumlah stok
    // berubah. Nilai dan pesan ikut membentuk identitas alert.
    return jsonEncode([
      item.id,
      item.namaBahan,
      item.kategori,
      item.jumlahStok,
      item.batasMinimum,
      item.message,
    ]);
  }

  String _makeStorageKey(String token) {
    // Hash deterministik token agar status baca tersimpan per akun tanpa
    // menyimpan token autentikasi sebagai bagian nama key.
    var first = 0x811c9dc5;
    var second = 0x9e3779b9;

    for (final unit in token.codeUnits) {
      first = ((first ^ unit) * 0x01000193) & 0xffffffff;
      second =
          ((second ^ (unit + 0x9e3779b9)) * 0x85ebca6b) & 0xffffffff;
    }

    final suffix =
        '${first.toRadixString(16).padLeft(8, '0')}'
        '${second.toRadixString(16).padLeft(8, '0')}';
    return 'sipentar_notification_read_$suffix';
  }

  @override
  void dispose() {
    _isDisposed = true;
    controller.removeListener(_onControllerChanged);
    controller.dispose();
    super.dispose();
  }
}
