import 'package:equatable/equatable.dart';

sealed class CustomAmountKeypadEvent extends Equatable {
  const CustomAmountKeypadEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CustomAmountDigitAppended extends CustomAmountKeypadEvent {
  const CustomAmountDigitAppended(this.token);

  final String token;

  @override
  List<Object?> get props => <Object?>[token];
}

final class CustomAmountPresetAdded extends CustomAmountKeypadEvent {
  const CustomAmountPresetAdded(this.deltaMinor);

  final int deltaMinor;

  @override
  List<Object?> get props => <Object?>[deltaMinor];
}

final class CustomAmountBackspacePressed extends CustomAmountKeypadEvent {
  const CustomAmountBackspacePressed();
}

final class CustomAmountNoteChanged extends CustomAmountKeypadEvent {
  const CustomAmountNoteChanged(this.value);

  final String value;

  @override
  List<Object?> get props => <Object?>[value];
}

final class CustomAmountCleared extends CustomAmountKeypadEvent {
  const CustomAmountCleared();
}
