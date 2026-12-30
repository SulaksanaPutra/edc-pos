import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';

sealed class CouponValidationResult extends Equatable {
  const CouponValidationResult();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CouponValidationSuccess extends CouponValidationResult {
  const CouponValidationSuccess(this.coupon);

  final AppliedCoupon coupon;

  @override
  List<Object?> get props => <Object?>[coupon];
}

final class CouponValidationFailure extends CouponValidationResult {
  const CouponValidationFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

abstract interface class CouponPort {
  Future<CouponValidationResult> validateCoupon({required String code, required int subtotalMinor});

  Future<List<AppliedCoupon>> getActiveCoupons();

  Future<CouponScanSession> createCouponSession({required String terminalId});

  Stream<String> watchCouponSession({required String sessionId});

  Future<void> dispose();
}
