import 'package:equatable/equatable.dart';

sealed class CouponRedeemEvent extends Equatable {
  const CouponRedeemEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CouponRedeemSessionStarted extends CouponRedeemEvent {
  const CouponRedeemSessionStarted();
}

final class CouponRedeemSessionClaimed extends CouponRedeemEvent {
  const CouponRedeemSessionClaimed(this.code);

  final String code;

  @override
  List<Object?> get props => <Object?>[code];
}
