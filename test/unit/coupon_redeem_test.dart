import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/coupon_bff_adapter.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/ports/coupon_port.dart';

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

  group('CouponBffAdapter', () {
    test('returns unavailable failure and empty active list when API request fails', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _MockHttpClientAdapter((options) async {
          throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
        });
      final adapter = CouponBffAdapter(dio: dio);
      final result = await adapter.validateCoupon(code: 'MEMBER10', subtotalMinor: 28000);
      expect(result, isA<CouponValidationFailure>());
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

      final adapter = CouponBffAdapter(dio: dio);

      final ok = await adapter.validateCoupon(code: ' member10 ', subtotalMinor: 28000);
      expect(ok, isA<CouponValidationSuccess>());
      final success = ok as CouponValidationSuccess;
      expect(success.coupon.code, 'MEMBER10');
      expect(success.coupon.discountType, CouponDiscountType.percentage);
      expect(success.coupon.discountValue, 1000);

      final belowMin = await adapter.validateCoupon(code: 'HEMAT10K', subtotalMinor: 30000);
      expect(belowMin, isA<CouponValidationFailure>());

      final unknown = await adapter.validateCoupon(code: 'NOPE99', subtotalMinor: 100000);
      expect(unknown, isA<CouponValidationFailure>());

      final active = await adapter.getActiveCoupons();
      expect(active, hasLength(1));
      expect(active.first.code, 'MEMBER10');
    });
  });
}
