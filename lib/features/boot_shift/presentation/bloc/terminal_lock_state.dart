import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/terminal_lock_mode.dart';

final class TerminalLockState extends Equatable {
  const TerminalLockState({
    required this.shift,
    this.mode = TerminalLockMode.ownerUnlock,
    this.isKeypadVisible = false,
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
  final bool isKeypadVisible;
  final String enteredPin;
  final bool isBusy;
  final bool isUnlocked;
  final Operator? unlockedByOperator;
  final bool wasSupervisorTakeover;
  final int heldOrdersCount;
  final Notice? errorMessage;
  final int shakeKey;

  bool get isPinComplete => enteredPin.length == requiredPinLength;

  TerminalLockState copyWith({
    ShiftSession? shift,
    TerminalLockMode? mode,
    bool? isKeypadVisible,
    String? enteredPin,
    bool? isBusy,
    bool? isUnlocked,
    Operator? unlockedByOperator,
    bool? wasSupervisorTakeover,
    int? heldOrdersCount,
    Notice? errorMessage,
    bool clearErrorMessage = false,
    int? shakeKey,
  }) {
    return TerminalLockState(
      shift: shift ?? this.shift,
      mode: mode ?? this.mode,
      isKeypadVisible: isKeypadVisible ?? this.isKeypadVisible,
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
    isKeypadVisible,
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
