/// Konfigurasi endpoint API SIPENTAR.
///
/// Override URL saat menjalankan/build aplikasi dengan:
/// `--dart-define=API_BASE_URL=https://domain-api.example/api/v1`.
/// Nilai harus memuat prefix `/api/v1` dan tidak diakhiri garis miring.
class ApiConfig {
  // static const String baseUrl = String.fromEnvironment(
  //   'API_BASE_URL',
  //   defaultValue: 'http://10.132.1.42:8000/api/v1',
  // );
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.18.10:8000/api/v1',
  );

  static const Duration connectionTimeout = Duration(seconds: 30);
  // The backend allows up to 30 seconds for CV inference.
  static const Duration diagnosisTimeout = Duration(seconds: 45);
}
