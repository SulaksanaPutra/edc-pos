import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/coupon_scan_session.dart';

final class CouponRedeemState extends Equatable {
  const CouponRedeemState({
    this.session,
    this.isCreatingSession = false,
    this.scannedCode,
    this.scanCount = 0,
  });

  final CouponScanSession? session;
  final bool isCreatingSession;
  final String? scannedCode;
  final int scanCount;

  CouponRedeemState copyWith({
    CouponScanSession? session,
    bool clearSession = false,
    bool? isCreatingSession,
    String? scannedCode,
    bool clearScannedCode = false,
    int? scanCount,
  }) {
    return CouponRedeemState(
      session: clearSession ? null : (session ?? this.session),
      isCreatingSession: isCreatingSession ?? this.isCreatingSession,
      scannedCode: clearScannedCode ? null : (scannedCode ?? this.scannedCode),
      scanCount: scanCount ?? this.scanCount,
    );
  }

  @override
  List<Object?> get props => <Object?>[session, isCreatingSession, scannedCode, scanCount];
}
