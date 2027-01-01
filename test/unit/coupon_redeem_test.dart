import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/coupon_bff_adapter.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';

import 'support/store_money_fixtures.dart';

final class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  group('AppliedCoupon & OrderPricingCalculator', () {
    test('percentage coupon computes integer discount and VAT 11%', () {
      const coupon = AppliedCoupon(
        minSubtotalMinor: zeroIdr,
        code: 'MEMBER10',
        label: 'Member 10% off',
        discountType: CouponDiscountType.percentage,
        discountValue: 1000,
      );

      final pricing = OrderPricingCalculator.calculate(
        settings: idrStoreMoney,
        subtotalMinor: const Money(70000, idr),
        discountMode: DiscountMode.none,
        hasCashTender: false,
        appliedCoupon: coupon,
      );

      expect(pricing.discountMinor, const Money(7000, idr));
      expect(pricing.netTaxableMinor, const Money(63000, idr));
      expect(pricing.taxMinor, const Money(6930, idr));
      expect(pricing.totalMinor, const Money(69930, idr));
    });

    test('fixed coupon enforces minSubtotalMinor and caps at subtotal', () {
      const coupon = AppliedCoupon(
        code: 'HEMAT10K',
        label: 'Rp 10.000 off',
        discountType: CouponDiscountType.fixed,
        discountValue: 10000,
        minSubtotalMinor: Money(50000, idr),
      );

      expect(coupon.computeDiscountMinor(const Money(40000, idr)), zeroIdr);
      expect(coupon.computeDiscountMinor(const Money(50000, idr)), const Money(10000, idr));
      expect(coupon.computeDiscountMinor(const Money(60000, idr)), const Money(10000, idr));
    });

    test('fixed coupon caps discount at subtotal when discount exceeds subtotal', () {
      const coupon = AppliedCoupon(
        minSubtotalMinor: zeroIdr,
        code: 'BIGOFF',
        label: 'Rp 100.000 off',
        discountType: CouponDiscountType.fixed,
        discountValue: 100000,
      );

      expect(coupon.computeDiscountMinor(const Money(35000, idr)), const Money(35000, idr));
    });
  });

  group('CouponBffAdapter', () {
    test('returns unavailable failure and empty active list when API request fails', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _MockHttpClientAdapter((options) async {
          throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
        });
      final adapter = CouponBffAdapter(storeSettings: const FixedStoreSettings(), dio: dio);
      final result = await adapter.validateCoupon(
        code: 'MEMBER10',
        subtotalMinor: const Money(28000, idr),
      );
      expect(result, isA<Err<AppliedCoupon>>());
      expect(await adapter.getActiveCoupons(), isEmpty);
    });

    test('validates coupon via BFF and enforces minimum subtotal', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _MockHttpClientAdapter((options) async {
          if (options.path == '/v1/coupons/redeem') {
            final data = options.data! as Map<String, Object?>;
            final code = data['code'] as String?;
            if (code == 'MEMBER10') {
              return _jsonResponse(<String, Object?>{
                'code': 'MEMBER10',
                'label': 'Member 10% off',
                'discountType': 'PERCENTAGE',
                'basisPoints': 1000,
                'minSubtotalMinor': 0,
              });
            }
            if (code == 'HEMAT10K') {
              return _jsonResponse(<String, Object?>{
                'code': 'HEMAT10K',
                'label': 'Rp 10.000 off',
                'discountType': 'FIXED',
                'fixedAmountMinor': 10000,
                'minSubtotalMinor': 50000,
              });
            }
            return _jsonResponse(<String, Object?>{'errorMessage': 'Not found'}, statusCode: 404);
          }
          if (options.path == '/v1/coupons') {
            return _jsonResponse(<Map<String, Object?>>[
              <String, Object?>{
                'code': 'MEMBER10',
                'label': 'Member 10% off',
                'discountType': 'PERCENTAGE',
                'basisPoints': 1000,
              },
            ]);
          }
          return _jsonResponse(<String, Object?>{}, statusCode: 404);
        });

      final adapter = CouponBffAdapter(storeSettings: const FixedStoreSettings(), dio: dio);

      final ok = await adapter.validateCoupon(
        code: ' member10 ',
        subtotalMinor: const Money(28000, idr),
      );
      expect(ok, isA<Ok<AppliedCoupon>>());
      final success = ok as Ok<AppliedCoupon>;
      expect(success.value.code, 'MEMBER10');
      expect(success.value.discountType, CouponDiscountType.percentage);
      expect(success.value.discountValue, 1000);

      final belowMin = await adapter.validateCoupon(
        code: 'HEMAT10K',
        subtotalMinor: const Money(30000, idr),
      );
      expect(belowMin, isA<Err<AppliedCoupon>>());

      final unknown = await adapter.validateCoupon(
        code: 'NOPE99',
        subtotalMinor: const Money(100000, idr),
      );
      expect(unknown, isA<Err<AppliedCoupon>>());
      expect(
        Notice.fromError((unknown as Err<AppliedCoupon>).error).code,
        NoticeCode.couponNotFound,
      );

      final active = await adapter.getActiveCoupons();
      expect(active, hasLength(1));
      expect(active.first.code, 'MEMBER10');
    });
  });
}
