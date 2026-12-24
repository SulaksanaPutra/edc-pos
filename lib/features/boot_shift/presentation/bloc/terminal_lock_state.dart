import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:equatable/equatable.dart';

/// Immutable state for `TerminalLockCubit`.
final class TerminalLockState extends Equatable {
  const TerminalLockState({
    required this.shift,
    this.mode = TerminalLockMode.ownerUnlock,
    this.enteredPin = '',
    this.isBusy = false,
    this.isUnlocked = false,
    this.unlockedByOperator,
    this.wasSupervisorTakeover = false,
    this.heldOrdersCount = 0,
    this.errorMessage,
    this.shakeKey = 0,
  });

  static const int requiredPinLength = 6;

  final ShiftSession shift;
  final TerminalLockMode mode;
  final String enteredPin;
  final bool isBusy;
  final bool isUnlocked;
  final Operator? unlockedByOperator;
  final bool wasSupervisorTakeover;
  final int heldOrdersCount;
  final String? errorMessage;
  final int shakeKey;

  bool get isPinComplete => enteredPin.length == requiredPinLength;

  TerminalLockState copyWith({
    ShiftSession? shift,
    TerminalLockMode? mode,
    String? enteredPin,
    bool? isBusy,
    bool? isUnlocked,
    Operator? unlockedByOperator,
    bool? wasSupervisorTakeover,
    int? heldOrdersCount,
    String? errorMessage,
    bool clearErrorMessage = false,
    int? shakeKey,
  }) {
    return TerminalLockState(
      shift: shift ?? this.shift,
      mode: mode ?? this.mode,
      enteredPin: enteredPin ?? this.enteredPin,
      isBusy: isBusy ?? this.isBusy,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedByOperator: unlockedByOperator ?? this.unlockedByOperator,
      wasSupervisorTakeover: wasSupervisorTakeover ?? this.wasSupervisorTakeover,
      heldOrdersCount: heldOrdersCount ?? this.heldOrdersCount,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      shakeKey: shakeKey ?? this.shakeKey,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    shift,
    mode,
    enteredPin,
    isBusy,
    isUnlocked,
    unlockedByOperator,
    wasSupervisorTakeover,
    heldOrdersCount,
    errorMessage,
    shakeKey,
  ];
}
