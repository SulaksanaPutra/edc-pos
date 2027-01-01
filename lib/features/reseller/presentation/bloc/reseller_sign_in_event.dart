import 'package:equatable/equatable.dart';

sealed class ResellerSignInEvent extends Equatable {
  const ResellerSignInEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ResellerSignInCodeChanged extends ResellerSignInEvent {
  const ResellerSignInCodeChanged(this.code);

  final String code;

  @override
  List<Object?> get props => <Object?>[code];
}

final class ResellerSignInPinDigitPressed extends ResellerSignInEvent {
  const ResellerSignInPinDigitPressed(this.digit);

  final String digit;

  @override
  List<Object?> get props => <Object?>[digit];
}

final class ResellerSignInPinBackspacePressed extends ResellerSignInEvent {
  const ResellerSignInPinBackspacePressed();
}

final class ResellerSignInPinCleared extends ResellerSignInEvent {
  const ResellerSignInPinCleared();
}

final class ResellerSignInSubmitted extends ResellerSignInEvent {
  const ResellerSignInSubmitted();
}
