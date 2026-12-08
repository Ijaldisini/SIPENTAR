/// Konfigurasi endpoint API SIPENTAR.
///
/// Override URL saat menjalankan/build aplikasi dengan:
/// `--dart-define=API_BASE_URL=https://domain-api.example/api/v1`.
/// Nilai harus memuat prefix `/api/v1` dan tidak diakhiri garis miring.
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.18.10:8000/api/v1',
  );

  static const Duration connectionTimeout = Duration(seconds: 30);
}
