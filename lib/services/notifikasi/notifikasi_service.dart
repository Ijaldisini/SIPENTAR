import 'dart:convert';

import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../../models/notifikasi/notifikasi_model.dart';

/// Service untuk mengambil notifikasi stok rendah dari backend SIPENTAR.
///
/// Endpoint yang digunakan:
/// - GET /notifikasi
///
/// Endpoint memerlukan autentikasi Sanctum dan mengembalikan array notifikasi
/// langsung di properti `data` (bukan ResourceCollection berpaginasi).
class NotifikasiService {
  final ApiClient _apiClient;
  final Future<String?> Function() _tokenProvider;

  NotifikasiService({
    ApiClient? apiClient,
    Future<String?> Function()? tokenProvider,
  }) : _apiClient = apiClient ?? ApiClient(),
       _tokenProvider = tokenProvider ?? TokenStorage.getToken;

  static const String _endpoint = '/notifikasi';

  Future<String> _getToken() async {
    final token = await _tokenProvider();

    if (token == null || token.trim().isEmpty) {
      throw const NotifikasiServiceException(
        message: 'Sesi login tidak ditemukan. Silakan login kembali.',
      );
    }

    return token.trim();
  }

  Map<String, dynamic> _decodeResponse(String responseBody) {
    final dynamic decoded;

    try {
      decoded = jsonDecode(responseBody);
    } on FormatException {
      throw const FormatException('Response server bukan JSON yang valid.');
    }

    if (decoded is! Map) {
      throw const FormatException('Format response server tidak valid.');
    }

    return Map<String, dynamic>.from(decoded);
  }

  String _messageFromResponse(
    Map<String, dynamic> responseJson, {
    String fallback = 'Permintaan notifikasi gagal.',
  }) {
    final errors = responseJson['errors'];

    if (errors is Map) {
      final validationMessages = <String>[];

      for (final value in errors.values) {
        if (value is List) {
          validationMessages.addAll(
            value
                .map((item) => item.toString())
                .where((message) => message.trim().isNotEmpty),
          );
        } else if (value is String && value.trim().isNotEmpty) {
          validationMessages.add(value.trim());
        }
      }

      if (validationMessages.isNotEmpty) {
        return validationMessages.join('\n');
      }
    }

    final message = responseJson['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }

    return fallback;
  }

  void _checkResponse(int statusCode, Map<String, dynamic> responseJson) {
    final isHttpSuccess = statusCode >= 200 && statusCode < 300;
    final apiSuccess = responseJson['success'];

    if (!isHttpSuccess || apiSuccess == false) {
      throw NotifikasiServiceException(
        message: _messageFromResponse(responseJson),
        statusCode: statusCode,
      );
    }

    if (apiSuccess != null && apiSuccess != true) {
      throw NotifikasiServiceException(
        message: _messageFromResponse(responseJson),
        statusCode: statusCode,
      );
    }
  }

  List<NotifikasiModel> _parseNotifikasiList(dynamic rawList) {
    if (rawList is! List) {
      throw const FormatException('Daftar notifikasi dari server tidak valid.');
    }

    return rawList
        .map((item) {
          if (item is! Map) {
            throw const FormatException('Format item notifikasi tidak valid.');
          }

          return NotifikasiModel.fromJson(Map<String, dynamic>.from(item));
        })
        .toList(growable: false);
  }

  /// Mengambil seluruh notifikasi stok yang berada pada atau di bawah batas
  /// minimum.
  ///
  /// Backend mengembalikan array langsung di `data`, tanpa pagination. Endpoint
  /// juga tidak menyediakan waktu notifikasi atau status sudah dibaca.
  Future<List<NotifikasiModel>> getNotifikasis() async {
    final token = await _getToken();
    final response = await _apiClient.get(_endpoint, token: token);

    final responseJson = _decodeResponse(response.body);
    _checkResponse(response.statusCode, responseJson);

    return _parseNotifikasiList(responseJson['data']);
  }

  /// Menutup HTTP client yang dimiliki service.
  void dispose() {
    _apiClient.dispose();
  }
}

/// Error terstruktur dari service notifikasi.
class NotifikasiServiceException implements Exception {
  final String message;
  final int? statusCode;

  const NotifikasiServiceException({required this.message, this.statusCode});

  @override
  String toString() => message;
}
