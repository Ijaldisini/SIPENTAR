/// Formatter jumlah penggunaan stok.
///
/// Menghilangkan nol desimal yang tidak diperlukan tanpa memakai regex
/// replacement group (`$1`), sehingga hasil tidak pernah menampilkan literal
/// `$1` pada UI.
class QuantityFormatter {
  const QuantityFormatter._();

  static String format(double value) {
    if (!value.isFinite) return value.toString();

    final fixed = value.toStringAsFixed(2);
    final decimalIndex = fixed.indexOf('.');
    if (decimalIndex == -1) return fixed;

    var end = fixed.length;
    while (end > decimalIndex + 1 && fixed[end - 1] == '0') {
      end--;
    }

    // Jika pecahan hanya berisi nol, tampilkan bilangan bulatnya.
    if (end == decimalIndex + 1) {
      return fixed.substring(0, decimalIndex);
    }

    return fixed.substring(0, end);
  }
}
