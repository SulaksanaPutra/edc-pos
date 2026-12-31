import 'package:meta/meta.dart';
import 'package:pos/domain/financial/money_formatter.dart';
import 'package:pos/domain/value_objects/currency.dart';

@immutable
final class Money implements Comparable<Money> {
  const Money(this.minor, this.currency);

  const Money.zero(this.currency) : minor = 0;

  final int minor;
  final Currency currency;

  bool get isZero => minor == 0;

  bool get isPositive => minor > 0;

  bool get isNegative => minor < 0;

  Money abs() => Money(minor.abs(), currency);

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  Money operator *(int factor) => Money(minor * factor, currency);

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

  String format({bool showPlusSign = false}) =>
      MoneyFormatter.format(minor, currency, showPlusSign: showPlusSign);

  void _assertSameCurrency(Money other) {
    if (currency != other.currency) {
      throw ArgumentError(
        'Cannot operate on Money with mismatched currencies: ${currency.code} vs ${other.currency.code}',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Money && other.minor == minor && other.currency == currency;
  }

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => format();
}
