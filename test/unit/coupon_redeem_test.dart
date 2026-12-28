import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/coupon_bff_adapter.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/ports/coupon_port.dart';

void main() {
  group('AppliedCoupon & OrderPricingCalculator', () {
    test('percentage coupon computes integer discount and PPN 11%', () {
      const coupon = AppliedCoupon(
        code: 'MEMBER10',
        label: 'Member 10% off',
        discountType: CouponDiscountType.percentage,
        discountValue: 1000,
      );

      final pricing = OrderPricingCalculator.calculate(
        subtotalMinor: 70000,
        discountMode: DiscountMode.none,
        hasCashTender: false,
        appliedCoupon: coupon,
      );

      expect(pricing.discountMinor, 7000);
      expect(pricing.netTaxableMinor, 63000);
      expect(pricing.taxMinor, 6930);
      expect(pricing.totalMinor, 69930);
    });

    test('fixed coupon enforces minSubtotalMinor and caps at subtotal', () {
      const coupon = AppliedCoupon(
        code: 'HEMAT10K',
        label: 'Rp 10.000 off',
        discountType: CouponDiscountType.fixed,
        discountValue: 10000,
        minSubtotalMinor: 50000,
      );

      expect(coupon.computeDiscountMinor(40000), 0);
      expect(coupon.computeDiscountMinor(50000), 10000);
      expect(coupon.computeDiscountMinor(60000), 10000);
    });

    test('fixed coupon caps discount at subtotal when discount exceeds subtotal', () {
      const coupon = AppliedCoupon(
        code: 'BIGOFF',
        label: 'Rp 100.000 off',
        discountType: CouponDiscountType.fixed,
        discountValue: 100000,
      );

      expect(coupon.computeDiscountMinor(35000), 35000);
    });
  });

  group('CouponBffAdapter offline fallback', () {
    final adapter = CouponBffAdapter();

    test('validates MEMBER10 case-insensitively', () async {
      final result = await adapter.validateCoupon(code: ' member10 ', subtotalMinor: 28000);
      expect(result, isA<CouponValidationSuccess>());
      final success = result as CouponValidationSuccess;
      expect(success.coupon.code, 'MEMBER10');
      expect(success.coupon.discountType, CouponDiscountType.percentage);
      expect(success.coupon.discountValue, 1000);
    });

    test('rejects HEMAT10K when subtotal is below minimum', () async {
      final result = await adapter.validateCoupon(code: 'HEMAT10K', subtotalMinor: 30000);
      expect(result, isA<CouponValidationFailure>());
    });

    test('rejects EXPIRED and unknown coupon codes', () async {
      final expired = await adapter.validateCoupon(code: 'EXPIRED', subtotalMinor: 100000);
      expect(expired, isA<CouponValidationFailure>());

      final unknown = await adapter.validateCoupon(code: 'NOPE99', subtotalMinor: 100000);
      expect(unknown, isA<CouponValidationFailure>());
    });
  });
}
