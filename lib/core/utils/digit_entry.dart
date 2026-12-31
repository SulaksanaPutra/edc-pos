abstract final class DigitEntry {
  static final RegExp _digits = RegExp(r'^\d+$');
  static final RegExp _leadingZeros = RegExp(r'^0+(?=\d)');

  static String? append({required String current, required String digits, required int maxDigits}) {
    if (!_digits.hasMatch(digits)) {
      return null;
    }
    final base = current == '0' ? '' : current;
    final next = '$base$digits'.replaceFirst(_leadingZeros, '');
    return next.length > maxDigits ? null : next;
  }
}
