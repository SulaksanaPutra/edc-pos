import 'package:equatable/equatable.dart';

sealed class QrisPaymentExecutionEvent extends Equatable {
  const QrisPaymentExecutionEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class QrisPaymentExecutionAuthorizationStarted extends QrisPaymentExecutionEvent {
  const QrisPaymentExecutionAuthorizationStarted();
}

final class QrisPaymentExecutionStatusCheckRequested extends QrisPaymentExecutionEvent {
  const QrisPaymentExecutionStatusCheckRequested({this.isManual = false});

  final bool isManual;

  @override
  List<Object?> get props => <Object?>[isManual];
}

final class QrisPaymentExecutionCountdownTicked extends QrisPaymentExecutionEvent {
  const QrisPaymentExecutionCountdownTicked();
}

final class QrisPaymentExecutionCancelled extends QrisPaymentExecutionEvent {
  const QrisPaymentExecutionCancelled();
}
