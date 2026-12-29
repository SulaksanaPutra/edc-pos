import 'package:dio/dio.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/ports/coupon_port.dart';

final class CouponBffAdapter implements CouponPort {
  CouponBffAdapter({Dio? dio}) : _dio = dio;

  final Dio? _dio;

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
      return const CouponValidationFailure(
        'Coupon service is unavailable. Please connect to the server.',
      );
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
      return const <AppliedCoupon>[];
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
}
