import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';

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

final class CheckoutSagaCodeCheckRequested extends CheckoutSagaEvent {
  const CheckoutSagaCodeCheckRequested();
}

final class CheckoutSagaPaymentCancelled extends CheckoutSagaEvent {
  const CheckoutSagaPaymentCancelled();
}
