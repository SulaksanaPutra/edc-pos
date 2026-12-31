import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class AppliedCoupon extends Equatable {
  const AppliedCoupon({
    required this.code,
    required this.label,
    required this.discountType,
    required this.discountValue,
    required this.minSubtotalMinor,
  });

  factory AppliedCoupon.fromJson(Map<String, Object?> json, Currency currency) {
    final code = _req<String>(json, 'code').trim().toUpperCase();
    final label = (json['label'] as String? ?? '').trim();
    final typeRaw = json['discountType'] as String? ?? 'PERCENTAGE';
    final discountType = CouponDiscountType.fromWireValue(typeRaw);
    final rawValue = switch (discountType) {
      CouponDiscountType.percentage => (json['basisPoints'] as int?) ?? 0,
      CouponDiscountType.fixed => (json['fixedAmountMinor'] as int?) ?? 0,
    };
    final minSubtotalMinor = Money((json['minSubtotalMinor'] as int?) ?? 0, currency);

    return AppliedCoupon(
      code: code,
      label: label.isEmpty ? code : label,
      discountType: discountType,
      discountValue: rawValue,
      minSubtotalMinor: minSubtotalMinor,
    );
  }

  final String code;
  final String label;
  final CouponDiscountType discountType;
  final int discountValue;
  final Money minSubtotalMinor;

  Money computeDiscountMinor(Money subtotalMinor) {
    if (!subtotalMinor.isPositive || discountValue <= 0 || subtotalMinor < minSubtotalMinor) {
      return Money.zero(subtotalMinor.currency);
    }
    final computed = switch (discountType) {
      CouponDiscountType.percentage => MoneyRounding.applyBasisPoints(subtotalMinor, discountValue),
      CouponDiscountType.fixed => Money(discountValue, subtotalMinor.currency),
    };
    return computed > subtotalMinor ? subtotalMinor : computed;
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'code': code,
    'label': label,
    'discountType': discountType.wireValue,
    if (discountType == CouponDiscountType.percentage) 'basisPoints': discountValue,
    if (discountType == CouponDiscountType.fixed) 'fixedAmountMinor': discountValue,
    'minSubtotalMinor': minSubtotalMinor.minor,
  };

  @override
  List<Object?> get props => <Object?>[code, label, discountType, discountValue, minSubtotalMinor];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
