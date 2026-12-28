import 'package:dio/dio.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/ports/coupon_port.dart';

final class CouponBffAdapter implements CouponPort {
  CouponBffAdapter({Dio? dio}) : _dio = dio;

  final Dio? _dio;

  static const Map<String, AppliedCoupon> _offlineFallbackCoupons = <String, AppliedCoupon>{
    'MEMBER10': AppliedCoupon(
      code: 'MEMBER10',
      label: 'Member 10% off',
      discountType: CouponDiscountType.percentage,
      discountValue: 1000,
    ),
    'WELCOME15': AppliedCoupon(
      code: 'WELCOME15',
      label: 'Welcome 15% off',
      discountType: CouponDiscountType.percentage,
      discountValue: 1500,
      minSubtotalMinor: 50000,
    ),
    'HEMAT10K': AppliedCoupon(
      code: 'HEMAT10K',
      label: 'Rp 10.000 off',
      discountType: CouponDiscountType.fixed,
      discountValue: 10000,
      minSubtotalMinor: 50000,
    ),
    'KOPI20': AppliedCoupon(
      code: 'KOPI20',
      label: 'Coffee Promo 20% off',
      discountType: CouponDiscountType.percentage,
      discountValue: 2000,
    ),
  };

  @override
  Future<CouponValidationResult> validateCoupon({
    required String code,
    required int subtotalMinor,
  }) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return const CouponValidationFailure('Enter a coupon code to apply.');
    }

    final dio = _dio;
    if (dio == null) {
      return _validateOffline(normalized, subtotalMinor);
    }

    try {
      final response = await dio.post<Map<String, Object?>>(
        '/v1/coupons/redeem',
        data: <String, Object?>{'code': normalized, 'subtotalMinor': subtotalMinor},
      );
      final data = response.data;
      if (data == null) {
        return const CouponValidationFailure('Could not validate coupon. Please try again.');
      }
      final coupon = AppliedCoupon.fromJson(data);
      if (subtotalMinor < coupon.minSubtotalMinor) {
        return CouponValidationFailure(
          'Minimum order ${IdrFormatter.format(coupon.minSubtotalMinor)} required for ${coupon.code}.',
        );
      }
      return CouponValidationSuccess(coupon);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return CouponValidationFailure(message.trim());
        }
      }
      if (error.response?.statusCode == 404) {
        return const CouponValidationFailure('Coupon code not found. Please check and try again.');
      }
      if (error.response?.statusCode == 400) {
        return const CouponValidationFailure('This coupon cannot be applied to your order.');
      }
      return const CouponValidationFailure('Unable to verify coupon right now. Please try again.');
    } on FormatException {
      return const CouponValidationFailure('Invalid coupon response. Please try again.');
    }
  }

  @override
  Future<List<AppliedCoupon>> getActiveCoupons() async {
    final dio = _dio;
    if (dio == null) {
      return _offlineFallbackCoupons.values.toList(growable: false);
    }
    try {
      final response = await dio.get<List<Object?>>('/v1/coupons');
      final data = response.data;
      if (data == null) {
        return const <AppliedCoupon>[];
      }
      final coupons = <AppliedCoupon>[];
      for (final raw in data) {
        if (raw is Map<String, Object?>) {
          coupons.add(AppliedCoupon.fromJson(raw));
        }
      }
      return coupons;
    } on DioException {
      return const <AppliedCoupon>[];
    } on FormatException {
      return const <AppliedCoupon>[];
    }
  }

  CouponValidationResult _validateOffline(String normalized, int subtotalMinor) {
    if (normalized == 'EXPIRED') {
      return const CouponValidationFailure('This coupon code has expired.');
    }
    final coupon = _offlineFallbackCoupons[normalized];
    if (coupon == null) {
      return const CouponValidationFailure('Coupon code not found. Please check and try again.');
    }
    if (subtotalMinor < coupon.minSubtotalMinor) {
      return CouponValidationFailure(
        'Minimum order ${IdrFormatter.format(coupon.minSubtotalMinor)} required for ${coupon.code}.',
      );
    }
    return CouponValidationSuccess(coupon);
  }
}
