import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:equatable/equatable.dart';

/// Events driving `CheckoutSagaBloc` (`#45`).
sealed class CheckoutSagaEvent extends Equatable {
  const CheckoutSagaEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CheckoutSagaLoaded extends CheckoutSagaEvent {
  const CheckoutSagaLoaded({required this.orderId});

  final String orderId;

  @override
  List<Object?> get props => <Object?>[orderId];
}

final class CheckoutSagaStarted extends CheckoutSagaEvent {
  const CheckoutSagaStarted();
}

final class CheckoutSagaExternalEventReceived extends CheckoutSagaEvent {
  const CheckoutSagaExternalEventReceived({
    required this.paymentLegId,
    required this.incomingState,
    required this.serverEventSeq,
    this.approvalCode,
  });

  final String paymentLegId;
  final PaymentLegState incomingState;
  final int serverEventSeq;
  final String? approvalCode;

  @override
  List<Object?> get props => <Object?>[paymentLegId, incomingState, serverEventSeq, approvalCode];
}
