import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/coupon_redeem_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/coupon_redeem_state.dart';
import 'package:pos/ports/coupon_port.dart';

export 'package:pos/features/pos_register/presentation/bloc/coupon_redeem_event.dart';
export 'package:pos/features/pos_register/presentation/bloc/coupon_redeem_state.dart';

class CouponRedeemBloc extends Bloc<CouponRedeemEvent, CouponRedeemState> {
  CouponRedeemBloc({
    CouponPort? couponPort,
    this.terminalId = 'POS-TERM-01',
    this.refreshInterval = const Duration(seconds: 60),
  }) : _couponPort = couponPort,
       super(const CouponRedeemState()) {
    on<CouponRedeemSessionStarted>(_onSessionStarted);
    on<CouponRedeemSessionClaimed>(_onSessionClaimed);
  }

  final CouponPort? _couponPort;
  final String terminalId;
  final Duration refreshInterval;
  StreamSubscription<String>? _sessionSubscription;
  Timer? _refreshTimer;

  Future<void> _onSessionStarted(
    CouponRedeemSessionStarted event,
    Emitter<CouponRedeemState> emit,
  ) async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    await _sessionSubscription?.cancel();
    _sessionSubscription = null;
    if (isClosed) {
      return;
    }

    final couponPort = _couponPort;
    if (couponPort == null) {
      emit(state.copyWith(isCreatingSession: false, clearSession: true));
      return;
    }

    emit(state.copyWith(isCreatingSession: true, clearSession: true, clearScannedCode: true));

    final session = await couponPort.createCouponSession(terminalId: terminalId);
    if (isClosed) {
      return;
    }

    emit(state.copyWith(session: session, isCreatingSession: false));

    _sessionSubscription = couponPort.watchCouponSession(sessionId: session.sessionId).listen((
      code,
    ) {
      if (isClosed) {
        return;
      }
      add(CouponRedeemSessionClaimed(code));
    });

    _scheduleAutoRefresh(
      issuedAtServerMs: session.issuedAtServerMs,
      expiresAtServerMs: session.expiresAtServerMs,
    );
  }

  void _scheduleAutoRefresh({required int issuedAtServerMs, required int expiresAtServerMs}) {
    _refreshTimer?.cancel();
    if (refreshInterval <= Duration.zero) {
      return;
    }
    var delay = refreshInterval;
    if (issuedAtServerMs > 0 && expiresAtServerMs > issuedAtServerMs) {
      final ttl = Duration(milliseconds: expiresAtServerMs - issuedAtServerMs);
      if (ttl < delay) {
        delay = ttl;
      }
    }
    _refreshTimer = Timer(delay, () {
      if (isClosed) {
        return;
      }
      add(const CouponRedeemSessionStarted());
    });
  }

  void _onSessionClaimed(CouponRedeemSessionClaimed event, Emitter<CouponRedeemState> emit) {
    final normalized = event.code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return;
    }
    _refreshTimer?.cancel();
    _refreshTimer = null;
    unawaited(_sessionSubscription?.cancel());
    _sessionSubscription = null;
    emit(state.copyWith(scannedCode: normalized, scanCount: state.scanCount + 1));
  }

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    await _sessionSubscription?.cancel();
    return super.close();
  }
}
