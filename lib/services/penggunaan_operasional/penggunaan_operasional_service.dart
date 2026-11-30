import 'dart:convert';

import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../../models/penggunaan_operasional/penggunaan_operasional_model.dart';

/// Mengakses endpoint penggunaan stok operasional.
///
/// Backend menyediakan GET dan POST saja untuk resource ini. Pencatatan
/// otomatis mengurangi stok di server, sehingga service tidak mengirim
/// [user_id] dan tidak melakukan pengurangan stok secara terpisah.
class PenggunaanOperasionalService {
  final ApiClient _apiClient;
  final Future<String?> Function() _tokenLoader;

  PenggunaanOperasionalService({
    ApiClient? apiClient,
    Future<String?> Function()? tokenLoader,
  }) : _apiClient = apiClient ?? ApiClient(),
       _tokenLoader = tokenLoader ?? TokenStorage.getToken;

  static const String _endpoint = '/penggunaan-operasional';

  Future<String> _getToken() async {
    final token = await _tokenLoader();

    if (token == null || token.trim().isEmpty) {
      throw const PenggunaanOperasionalServiceException(
        'Sesi login tidak ditemukan.',
      );
    }

    return token;
  }

  dynamic _decodeResponse(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const FormatException('Response server bukan JSON yang valid.');
    }
  }

  void _checkResponse(int statusCode, Map<String, dynamic> json) {
    if (statusCode < 200 || statusCode >= 300 || json['success'] != true) {
      throw PenggunaanOperasionalServiceException(
        _getErrorMessage(json),
        statusCode,
      );
    }
  }

  String _getErrorMessage(Map<String, dynamic> json) {
    final errors = json['errors'];

    if (errors is Map) {
      for (final error in errors.values) {
        if (error is List && error.isNotEmpty) {
          return error.first.toString();
        }

        if (error is String && error.isNotEmpty) {
          return error;
        }
      }
    }

    final message = json['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message;
    }

    return 'Terjadi kesalahan pada penggunaan operasional.';
  }

  Map<String, dynamic> _parseResponseMap(dynamic decoded, String context) {
    if (decoded is! Map) {
      throw FormatException('Format response $context tidak valid.');
    }

    return Map<String, dynamic>.from(decoded);
  }

  PenggunaanOperasionalModel _parsePenggunaan(dynamic data) {
    if (data is! Map) {
      throw const FormatException(
        'Format data penggunaan operasional tidak valid.',
      );
    }

    return PenggunaanOperasionalModel.fromJson(Map<String, dynamic>.from(data));
  }

  int _parseMetaInt(dynamic value, String field, int fallback) {
    if (value is int) return value;
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }

    if (value == null) return fallback;

    throw FormatException(
      'Metadata $field penggunaan operasional tidak valid.',
    );
  }

  String _toApiDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Mengambil satu halaman riwayat penggunaan operasional.
  ///
  /// Filter tanggal dikirim sebagai `from` dan `to` dengan format `YYYY-MM-DD`.
  Future<PenggunaanOperasionalPageResult> getPenggunaanOperasionalPage({
    int page = 1,
    int perPage = 15,
    int? stokId,
    DateTime? from,
    DateTime? to,
  }) async {
    if (page < 1) {
      throw ArgumentError.value(page, 'page', 'Harus lebih besar dari 0.');
    }
    if (perPage < 1) {
      throw ArgumentError.value(
        perPage,
        'perPage',
        'Harus lebih besar dari 0.',
      );
    }
    if (stokId != null && stokId < 1) {
      throw ArgumentError.value(stokId, 'stokId', 'Harus lebih besar dari 0.');
    }

    final token = await _getToken();
    final queryParameters = <String, String>{
      'page': page.toString(),
      'per_page': perPage.toString(),
    };

    if (stokId != null) queryParameters['stok_id'] = stokId.toString();
    if (from != null) queryParameters['from'] = _toApiDate(from);
    if (to != null) queryParameters['to'] = _toApiDate(to);

    final response = await _apiClient.get(
      _endpoint,
      queryParameters: queryParameters,
      token: token,
    );

    final json = _parseResponseMap(
      _decodeResponse(response.body),
      'daftar penggunaan operasional',
    );
    _checkResponse(response.statusCode, json);

    final result = json['data'];
    if (result is! Map || result['data'] is! List) {
      throw const FormatException(
        'Daftar penggunaan operasional tidak ditemukan.',
      );
    }

    final rawMeta = result['meta'];
    if (rawMeta is! Map) {
      throw const FormatException(
        'Metadata pagination penggunaan operasional tidak ditemukan.',
      );
    }

    final meta = Map<String, dynamic>.from(rawMeta);
    final rawItems = result['data'] as List;

    return PenggunaanOperasionalPageResult(
      items: rawItems.map(_parsePenggunaan).toList(growable: false),
      currentPage: _parseMetaInt(meta['current_page'], 'current_page', page),
      lastPage: _parseMetaInt(meta['last_page'], 'last_page', page),
      perPage: _parseMetaInt(meta['per_page'], 'per_page', perPage),
      total: _parseMetaInt(meta['total'], 'total', rawItems.length),
    );
  }

  /// Menyimpan penggunaan dan menerima data catatan hasil dari backend.
  ///
  /// Backend mengambil `user_id` dari sesi autentikasi dan mengurangi stok
  /// secara otomatis pada proses penyimpanan.
  Future<PenggunaanOperasionalModel> createPenggunaanOperasional({
    required int stokId,
    required DateTime tanggal,
    required double jumlah,
    String? keterangan,
  }) async {
    if (stokId < 1) {
      throw ArgumentError.value(stokId, 'stokId', 'Harus lebih besar dari 0.');
    }
    if (!jumlah.isFinite || jumlah < 0.01) {
      throw ArgumentError.value(jumlah, 'jumlah', 'Minimal 0.01.');
    }

    final token = await _getToken();
    final response = await _apiClient.post(
      _endpoint,
      body: {
        'stok_id': stokId,
        'tanggal': _toApiDate(tanggal),
        'jumlah': jumlah,
        'keterangan': keterangan?.trim().isEmpty == true
            ? null
            : keterangan?.trim(),
      },
      token: token,
    );

    final json = _parseResponseMap(
      _decodeResponse(response.body),
      'simpan penggunaan operasional',
    );
    _checkResponse(response.statusCode, json);

    return _parsePenggunaan(json['data']);
  }

  void dispose() {
    _apiClient.dispose();
  }
}

class PenggunaanOperasionalServiceException implements Exception {
  final String message;
  final int? statusCode;

  const PenggunaanOperasionalServiceException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class PenggunaanOperasionalPageResult {
  final List<PenggunaanOperasionalModel> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const PenggunaanOperasionalPageResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  bool get hasMore => currentPage < lastPage;
}
