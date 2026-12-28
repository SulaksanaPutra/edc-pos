import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:meta/meta.dart';

@immutable
final class MoneyIdr implements Comparable<MoneyIdr> {
  const MoneyIdr(this.minor);

  static const MoneyIdr zero = MoneyIdr(0);

  final int minor;

  bool get isZero => minor == 0;

  bool get isPositive => minor > 0;

  bool get isNegative => minor < 0;

  MoneyIdr abs() => MoneyIdr(minor.abs());

  MoneyIdr operator +(MoneyIdr other) => MoneyIdr(minor + other.minor);

  MoneyIdr operator -(MoneyIdr other) => MoneyIdr(minor - other.minor);

  MoneyIdr operator -() => MoneyIdr(-minor);

  MoneyIdr operator *(int factor) => MoneyIdr(minor * factor);

  bool operator <(MoneyIdr other) => minor < other.minor;

  bool operator <=(MoneyIdr other) => minor <= other.minor;

  bool operator >(MoneyIdr other) => minor > other.minor;

  bool operator >=(MoneyIdr other) => minor >= other.minor;

  @override
  int compareTo(MoneyIdr other) => minor.compareTo(other.minor);

  String format({bool showPlusSign = false}) {
    return IdrFormatter.format(minor, showPlusSign: showPlusSign);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MoneyIdr && other.minor == minor;
  }

  @override
  int get hashCode => minor.hashCode;

  @override
  String toString() => format();
}
