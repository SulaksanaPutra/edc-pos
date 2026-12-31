import 'package:pos/domain/value_objects/currency.dart';

abstract final class MoneyFormatter {
  static final RegExp _endsWithLetter = RegExp(r'[A-Za-z.]$');

  static String symbolPrefix(Currency currency) =>
      _endsWithLetter.hasMatch(currency.symbol) ? '${currency.symbol} ' : currency.symbol;

  static String format(int minor, Currency currency, {bool showPlusSign = false}) {
    final sign = minor < 0
        ? '-'
        : showPlusSign
        ? '+'
        : '';
    return '$sign${symbolPrefix(currency)}${formatNumber(minor.abs(), currency)}';
  }

  static String formatNumber(int minor, Currency currency) {
    final digits = '${minor.abs()}'.padLeft(currency.decimalDigits + 1, '0');
    final wholeLength = digits.length - currency.decimalDigits;
    final buffer = StringBuffer(minor < 0 ? '-' : '');
    for (var i = 0; i < wholeLength; i++) {
      if (i > 0 && (wholeLength - i) % 3 == 0) {
        buffer.write(currency.groupSeparator);
      }
      buffer.write(digits[i]);
    }
    if (currency.decimalDigits > 0) {
      buffer
        ..write(currency.decimalSeparator)
        ..write(digits.substring(wholeLength));
    }
    return buffer.toString();
  }
}
