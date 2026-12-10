import 'package:flutter/foundation.dart';

/// Melacak generasi sesi aktif agar widget terautentikasi dapat membatalkan
/// respons gambar yang kedaluwarsa saat logout, pindah akun, atau 401.
class SessionScope {
  SessionScope._();

  static final ValueNotifier<int> generation = ValueNotifier<int>(0);

  static void invalidate() {
    generation.value = generation.value + 1;
  }
}
