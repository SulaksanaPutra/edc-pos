/// Pure-Dart Indonesian Rupiah formatter producing dot-delimited strings.
abstract final class IdrFormatter {
  /// Formats [minor] integer rupiah into `Rp XX.XXX`, `-Rp XX.XXX`, or `+Rp 0`.
  static String format(int minor, {bool showPlusSign = false}) {
    final isNegative = minor < 0;
    final digits = minor.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final formattedDigits = buffer.toString();
    if (isNegative) {
      return '-Rp $formattedDigits';
    }
    if (showPlusSign) {
      return '+Rp $formattedDigits';
    }
    return 'Rp $formattedDigits';
  }
}
