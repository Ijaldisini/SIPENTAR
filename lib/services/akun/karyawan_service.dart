import 'dart:convert';

import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../../models/auth/user_model.dart';

/// Service untuk mengambil dan mengelola data akun karyawan.
///
/// Endpoint backend hanya dapat diakses oleh pemilik:
/// - GET    /karyawan
/// - POST   /karyawan
/// - GET    /karyawan/{id}
/// - PUT    /karyawan/{id}
///
/// Status akun dikirim sebagai boolean `is_active`. Backend mewajibkan
/// `nama` dan `username` pada PUT, meskipun perubahan yang dilakukan hanya
/// pada status aktif/nonaktif.
class KaryawanService {
  final ApiClient _apiClient;
  final Future<String?> Function() _tokenProvider;

  KaryawanService({
    ApiClient? apiClient,
    Future<String?> Function()? tokenProvider,
  }) : _apiClient = apiClient ?? ApiClient(),
       _tokenProvider = tokenProvider ?? TokenStorage.getToken;

  Future<String> _getToken() async {
    final token = await _tokenProvider();

    if (token == null || token.trim().isEmpty) {
      throw const KaryawanServiceException('Sesi login tidak ditemukan.');
    }

    return token.trim();
  }

  dynamic _decodeResponse(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const FormatException('Response server bukan JSON yang valid.');
    }
  }

  Map<String, dynamic> _decodeMap(String body, String errorMessage) {
    final decoded = _decodeResponse(body);

    if (decoded is! Map) {
      throw FormatException(errorMessage);
    }

    return Map<String, dynamic>.from(decoded);
  }

  void _checkResponse(int statusCode, Map<String, dynamic> json) {
    if (statusCode < 200 || statusCode >= 300 || json['success'] != true) {
      throw KaryawanServiceException(_getErrorMessage(json), statusCode);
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

    if (message is String && message.isNotEmpty) {
      return message;
    }

    return 'Terjadi kesalahan pada data karyawan.';
  }

  UserModel _parseUser(dynamic data) {
    if (data is! Map) {
      throw const FormatException('Format data karyawan tidak valid.');
    }

    return UserModel.fromJson(Map<String, dynamic>.from(data));
  }

  /// Mengambil satu halaman daftar karyawan.
  Future<KaryawanPageResult> getEmployeesPage({
    int page = 1,
    int perPage = 15,
  }) async {
    if (page < 1 || perPage < 1) {
      throw ArgumentError('page dan perPage harus lebih besar dari 0.');
    }

    final token = await _getToken();
    final response = await _apiClient.get(
      '/karyawan',
      queryParameters: {
        'page': page.toString(),
        'per_page': perPage.toString(),
      },
      token: token,
    );

    final json = _decodeMap(
      response.body,
      'Format response daftar karyawan tidak valid.',
    );
    _checkResponse(response.statusCode, json);

    final result = json['data'];

    if (result is! Map || result['data'] is! List) {
      throw const FormatException('Daftar karyawan tidak ditemukan.');
    }

    final rawEmployees = result['data'] as List;
    final rawMeta = result['meta'];

    if (rawMeta is! Map) {
      throw const FormatException('Metadata pagination tidak ditemukan.');
    }

    int parseNumber(dynamic value, int fallback) {
      if (value is int) return value;
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    return KaryawanPageResult(
      employees: rawEmployees.map(_parseUser).toList(),
      currentPage: parseNumber(rawMeta['current_page'], page),
      lastPage: parseNumber(rawMeta['last_page'], page),
      total: parseNumber(rawMeta['total'], rawEmployees.length),
    );
  }

  Future<List<UserModel>> getEmployees({int page = 1, int perPage = 15}) async {
    final result = await getEmployeesPage(page: page, perPage: perPage);
    return result.employees;
  }

  /// Membuat akun karyawan.
  ///
  /// Backend mengatur role menjadi `pegawai` dan default `is_active` menjadi
  /// true ketika field status tidak dikirim.
  Future<UserModel> createEmployee({
    required String nama,
    required String username,
    required String password,
  }) async {
    final token = await _getToken();
    final response = await _apiClient.post(
      '/karyawan',
      body: {
        'nama': nama.trim(),
        'username': username.trim(),
        'password': password,
      },
      token: token,
    );

    final json = _decodeMap(
      response.body,
      'Format response tambah karyawan tidak valid.',
    );
    _checkResponse(response.statusCode, json);

    return _parseUser(json['data']);
  }

  /// Mengambil detail satu akun karyawan.
  Future<UserModel> getEmployeeById({required int id}) async {
    if (id < 1) {
      throw ArgumentError.value(
        id,
        'id',
        'ID karyawan harus lebih besar dari 0.',
      );
    }

    final token = await _getToken();
    final response = await _apiClient.get('/karyawan/$id', token: token);

    final json = _decodeMap(
      response.body,
      'Format response detail karyawan tidak valid.',
    );
    _checkResponse(response.statusCode, json);

    return _parseUser(json['data']);
  }

  /// Memperbarui data karyawan dan, bila dikirim, status aktif/nonaktif.
  ///
  /// `nama` dan `username` wajib tetap dikirim sesuai KaryawanUpdateRequest
  /// backend. [isActive] bersifat opsional agar pemanggil lama tetap kompatibel
  /// dan tidak mengubah status secara tidak sengaja.
  Future<UserModel> updateEmployee({
    required int id,
    required String nama,
    required String username,
    String? password,
    bool? isActive,
  }) async {
    if (id < 1) {
      throw ArgumentError.value(
        id,
        'id',
        'ID karyawan harus lebih besar dari 0.',
      );
    }

    final token = await _getToken();
    final body = <String, dynamic>{
      'nama': nama.trim(),
      'username': username.trim(),
    };

    if (password != null && password.isNotEmpty) {
      body['password'] = password;
    }

    if (isActive != null) {
      body['is_active'] = isActive;
    }

    final response = await _apiClient.put(
      '/karyawan/$id',
      body: body,
      token: token,
    );

    final json = _decodeMap(
      response.body,
      'Format response edit karyawan tidak valid.',
    );
    _checkResponse(response.statusCode, json);

    return _parseUser(json['data']);
  }

  void dispose() {
    _apiClient.dispose();
  }
}

class KaryawanServiceException implements Exception {
  final String message;
  final int? statusCode;

  const KaryawanServiceException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class KaryawanPageResult {
  final List<UserModel> employees;
  final int currentPage;
  final int lastPage;
  final int total;

  const KaryawanPageResult({
    required this.employees,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });
}
