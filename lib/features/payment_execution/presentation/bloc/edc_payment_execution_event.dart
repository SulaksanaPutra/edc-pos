import 'package:equatable/equatable.dart';
import 'package:pos/ports/edc_driver_port.dart';

sealed class EdcPaymentExecutionEvent extends Equatable {
  const EdcPaymentExecutionEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class EdcPaymentExecutionSaleStarted extends EdcPaymentExecutionEvent {
  const EdcPaymentExecutionSaleStarted({this.reuseIdempotencyKey});

  final String? reuseIdempotencyKey;

  @override
  List<Object?> get props => <Object?>[reuseIdempotencyKey];
}

final class EdcPaymentExecutionSaleCancelled extends EdcPaymentExecutionEvent {
  const EdcPaymentExecutionSaleCancelled();
}

final class EdcPaymentExecutionFrameReceived extends EdcPaymentExecutionEvent {
  const EdcPaymentExecutionFrameReceived({required this.frame});

  final EdcFrame frame;

  @override
  List<Object?> get props => <Object?>[frame];
}

final class EdcPaymentExecutionStreamErrorReceived extends EdcPaymentExecutionEvent {
  const EdcPaymentExecutionStreamErrorReceived({required this.errorMessage});

  final String errorMessage;

  @override
  List<Object?> get props => <Object?>[errorMessage];
}

final class EdcPaymentExecutionStreamEnded extends EdcPaymentExecutionEvent {
  const EdcPaymentExecutionStreamEnded();
}

final class EdcPaymentExecutionCancelTimedOut extends EdcPaymentExecutionEvent {
  const EdcPaymentExecutionCancelTimedOut();
}
