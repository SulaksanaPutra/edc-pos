import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:meta/meta.dart';

/// Immutable integer-only Indonesian Rupiah value object (Rp 1 = 1).
@immutable
final class MoneyIdr implements Comparable<MoneyIdr> {
  const MoneyIdr(this.minor);

  /// Zero rupiah constant.
  static const MoneyIdr zero = MoneyIdr(0);

  /// Signed int64 minor units (Rp 1 = 1).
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

  /// Formats as dot-delimited Indonesian Rupiah (e.g. `Rp 163.836`).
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
