import 'package:equatable/equatable.dart';
import 'package:pos/features/boot_shift/application/terminal_lock_mode.dart';

sealed class TerminalLockEvent extends Equatable {
  const TerminalLockEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class TerminalLockShiftRequested extends TerminalLockEvent {
  const TerminalLockShiftRequested();
}

final class TerminalLockModeSelected extends TerminalLockEvent {
  const TerminalLockModeSelected(this.mode);

  final TerminalLockMode mode;

  @override
  List<Object?> get props => <Object?>[mode];
}

final class TerminalLockKeypadHidden extends TerminalLockEvent {
  const TerminalLockKeypadHidden();
}

final class TerminalLockPinDigitPressed extends TerminalLockEvent {
  const TerminalLockPinDigitPressed(this.digit);

  final String digit;

  @override
  List<Object?> get props => <Object?>[digit];
}

final class TerminalLockPinBackspacePressed extends TerminalLockEvent {
  const TerminalLockPinBackspacePressed();
}

final class TerminalLockPinCleared extends TerminalLockEvent {
  const TerminalLockPinCleared();
}

final class TerminalLockPinSubmitted extends TerminalLockEvent {
  const TerminalLockPinSubmitted();
}
