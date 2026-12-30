import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class CouponPort {
  Future<Result<AppliedCoupon>> validateCoupon({
    required String code,
    required Money subtotalMinor,
  });

  Future<List<AppliedCoupon>> getActiveCoupons();

  Future<CouponScanSession> createCouponSession({required String terminalId});

  Stream<String> watchCouponSession({required String sessionId});

  Future<void> dispose();
}
