import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/utils/session_context.dart';
import 'package:aegistill_mpos/domain/entities/exception_event.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/exception_status.dart';
import 'package:aegistill_mpos/domain/enums/exception_type.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:aegistill_mpos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/terminal_lock_state.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Controller for `TerminalLockModal` managing shift-preserving LOCKED WAL transitions,
/// active owner unlock, Supervisor Takeover audit persistence, and 01D lockout escalation.
class TerminalLockCubit extends Cubit<TerminalLockState> {
  TerminalLockCubit({
    required ShiftSession initialShift,
    required List<Operator> operators,
    required WalRepositoryPort walRepository,
    required SessionContext sessionContext,
    required PinLockoutCubit lockoutCubit,
    required DualClock clock,
    PinHashVerifier? pinVerifier,
  }) : _operators = List<Operator>.unmodifiable(operators),
       _walRepository = walRepository,
       _sessionContext = sessionContext,
       _lockoutCubit = lockoutCubit,
       _clock = clock,
       _pinVerifier = pinVerifier ?? defaultVerifyPinHash,
       super(TerminalLockState(shift: initialShift));

  final List<Operator> _operators;
  final WalRepositoryPort _walRepository;
  final SessionContext _sessionContext;
  final PinLockoutCubit _lockoutCubit;
  final DualClock _clock;
  final PinHashVerifier _pinVerifier;

  /// Persists `ShiftSession.status = ShiftStatus.locked` to WAL while leaving
  /// the open batch and all Held Orders untouched.
  Future<void> lockShift() async {
    emit(state.copyWith(isBusy: true, clearErrorMessage: true));
    try {
      final lockedShift = state.shift.copyWith(status: ShiftStatus.locked);
      await _walRepository.saveShiftSession(lockedShift);
      final heldOrders = await _walRepository.getHeldOrders(lockedShift.id);
      if (isClosed) {
        return;
      }
      _sessionContext.setActiveShift(lockedShift);
      emit(
        state.copyWith(
          shift: lockedShift,
          heldOrdersCount: heldOrders.length,
          isBusy: false,
          isUnlocked: false,
          clearErrorMessage: true,
        ),
      );
    } on Object {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: 'Unable to persist terminal lock state. Please retry.',
        ),
      );
    }
  }

  void setMode(TerminalLockMode mode) {
    if (state.mode == mode || state.isBusy) {
      return;
    }
    emit(state.copyWith(mode: mode, enteredPin: '', clearErrorMessage: true));
  }

  void appendDigit(String digit) {
    if (state.isBusy ||
        _lockoutCubit.state.isKeypadLocked ||
        state.enteredPin.length >= TerminalLockState.requiredPinLength) {
      return;
    }
    if (digit.length != 1 || digit.codeUnitAt(0) < 48 || digit.codeUnitAt(0) > 57) {
      return;
    }
    emit(state.copyWith(enteredPin: '${state.enteredPin}$digit', clearErrorMessage: true));
  }

  void backspace() {
    if (state.isBusy || _lockoutCubit.state.isKeypadLocked || state.enteredPin.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        enteredPin: state.enteredPin.substring(0, state.enteredPin.length - 1),
        clearErrorMessage: true,
      ),
    );
  }

  void clearPin() {
    if (state.isBusy || _lockoutCubit.state.isKeypadLocked) {
      return;
    }
    emit(state.copyWith(enteredPin: '', clearErrorMessage: true));
  }

  /// Validates the entered 6-digit PIN for either active owner unlock or Supervisor Takeover.
  Future<bool> submitPin() async {
    if (state.isBusy || _lockoutCubit.state.isKeypadLocked) {
      return false;
    }
    if (!state.isPinComplete) {
      emit(state.copyWith(errorMessage: 'Enter a 6-digit passcode to unlock.'));
      return false;
    }

    emit(state.copyWith(isBusy: true, clearErrorMessage: true));
    final pin = state.enteredPin;

    if (state.mode == TerminalLockMode.ownerUnlock) {
      return _handleOwnerUnlock(pin);
    }
    return _handleSupervisorTakeover(pin);
  }

  Future<bool> _handleOwnerUnlock(String pin) async {
    Operator? activeOwner;
    for (final op in _operators) {
      if (op.isActive && op.id == state.shift.activeOperatorId) {
        activeOwner = op;
        break;
      }
    }

    if (activeOwner == null || !_pinVerifier(activeOwner, pin)) {
      _lockoutCubit.recordFailedAttempt();
      final msg =
          _lockoutCubit.state.inlineWarning ??
          'Invalid passcode for active shift owner. Try again or use Supervisor Takeover.';
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: msg,
          shakeKey: state.shakeKey + 1,
        ),
      );
      return false;
    }

    try {
      final resumedShift = state.shift.copyWith(status: ShiftStatus.open);
      await _walRepository.saveShiftSession(resumedShift);
      if (isClosed) {
        return false;
      }
      _lockoutCubit.recordSuccess();
      _sessionContext
        ..setActiveShift(resumedShift)
        ..setActiveOperator(activeOwner);
      emit(
        state.copyWith(
          shift: resumedShift,
          enteredPin: '',
          isBusy: false,
          isUnlocked: true,
          unlockedByOperator: activeOwner,
          wasSupervisorTakeover: false,
          clearErrorMessage: true,
        ),
      );
      return true;
    } on Object {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: 'Unable to resume shift right now. Please retry.',
        ),
      );
      return false;
    }
  }

  Future<bool> _handleSupervisorTakeover(String pin) async {
    Operator? supervisor;
    Operator? nonSupervisorMatch;
    for (final op in _operators) {
      if (!op.isActive) {
        continue;
      }
      if (_pinVerifier(op, pin)) {
        if (op.role == OperatorRole.supervisor) {
          supervisor = op;
          break;
        }
        nonSupervisorMatch = op;
      }
    }

    if (supervisor == null) {
      _lockoutCubit.recordFailedAttempt();
      final msg = nonSupervisorMatch != null
          ? 'Supervisor role required for shift takeover.'
          : (_lockoutCubit.state.inlineWarning ?? 'Invalid supervisor PIN.');
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: msg,
          shakeKey: state.shakeKey + 1,
        ),
      );
      return false;
    }

    try {
      final previousOperatorId = state.shift.activeOperatorId;
      final nowServerMs = _clock.serverSyncedMs;
      final nowMonotonicMs = _clock.monotonicMs;
      final updatedShift = state.shift.copyWith(
        status: ShiftStatus.open,
        activeOperatorId: supervisor.id,
      );
      final auditEvent = ExceptionEvent(
        id: 'audit-takeover-${updatedShift.id}-$nowMonotonicMs',
        type: ExceptionType.eodMismatch,
        gatewayRef: 'supervisor-takeover:${updatedShift.id}:$previousOperatorId->${supervisor.id}',
        amountMinor: 0,
        status: ExceptionStatus.resolved,
        resolvedBySupervisorId: supervisor.id,
        createdAtServerMs: nowServerMs,
        resolvedAtServerMs: nowServerMs,
      );

      await _walRepository.saveShiftSession(updatedShift);
      await _walRepository.saveExceptionEvent(auditEvent);
      if (isClosed) {
        return false;
      }
      _lockoutCubit.recordSuccess();
      _sessionContext
        ..setActiveShift(updatedShift)
        ..setActiveOperator(supervisor);
      emit(
        state.copyWith(
          shift: updatedShift,
          enteredPin: '',
          isBusy: false,
          isUnlocked: true,
          unlockedByOperator: supervisor,
          wasSupervisorTakeover: true,
          clearErrorMessage: true,
        ),
      );
      return true;
    } on Object {
      if (isClosed) {
        return false;
      }
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: 'Unable to complete supervisor takeover. Please retry.',
        ),
      );
      return false;
    }
  }
}
