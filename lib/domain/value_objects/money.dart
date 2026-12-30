import 'package:meta/meta.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

@immutable
final class Money implements Comparable<Money> {
  const Money(this.minor, {this.currencyCode = defaultCurrencyCode});

  const Money.idr(int minor) : this(minor, currencyCode: defaultCurrencyCode);

  static const String defaultCurrencyCode = 'IDR';
  static const Money zero = Money(0);

  final int minor;
  final String currencyCode;

  bool get isZero => minor == 0;

  bool get isPositive => minor > 0;

  bool get isNegative => minor < 0;

  Money abs() => Money(minor.abs(), currencyCode: currencyCode);

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minor + other.minor, currencyCode: currencyCode);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minor - other.minor, currencyCode: currencyCode);
  }

  Money operator -() => Money(-minor, currencyCode: currencyCode);

  Money operator *(int factor) => Money(minor * factor, currencyCode: currencyCode);

  bool operator <(Money other) {
    _assertSameCurrency(other);
    return minor < other.minor;
  }

  bool operator <=(Money other) {
    _assertSameCurrency(other);
    return minor <= other.minor;
  }

  bool operator >(Money other) {
    _assertSameCurrency(other);
    return minor > other.minor;
  }

  bool operator >=(Money other) {
    _assertSameCurrency(other);
    return minor >= other.minor;
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  String format({bool showPlusSign = false}) {
    if (currencyCode == defaultCurrencyCode) {
      return IdrFormatter.format(minor, showPlusSign: showPlusSign);
    }
    final absValue = minor.abs();
    final sign = minor < 0
        ? '-'
        : showPlusSign && minor > 0
        ? '+'
        : '';
    return '$sign$currencyCode $absValue';
  }

  void _assertSameCurrency(Money other) {
    if (currencyCode != other.currencyCode) {
      throw ArgumentError(
        'Cannot operate on Money with mismatched currencies: $currencyCode vs ${other.currencyCode}',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Money && other.minor == minor && other.currencyCode == currencyCode;
  }

  @override
  int get hashCode => Object.hash(minor, currencyCode);

  @override
  String toString() => format();
}
