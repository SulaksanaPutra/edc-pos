import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:pos/features/boot_shift/application/terminal_lock_mode.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_event.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_state.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_event.dart';
export 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_state.dart';

class TerminalLockBloc extends Bloc<TerminalLockEvent, TerminalLockState> {
  TerminalLockBloc({
    required ShiftSession initialShift,
    required List<Operator> operators,
    required WalRepositoryPort walRepository,
    required SessionContext sessionContext,
    required PinLockoutBloc lockoutBloc,
    required DualClock clock,
    PinHashVerifier? pinVerifier,
  }) : _operators = List<Operator>.unmodifiable(operators),
       _walRepository = walRepository,
       _sessionContext = sessionContext,
       _lockoutBloc = lockoutBloc,
       _clock = clock,
       _pinVerifier = pinVerifier ?? defaultVerifyPinHash,
       super(TerminalLockState(shift: initialShift)) {
    on<TerminalLockShiftRequested>(_onShiftRequested);
    on<TerminalLockModeSelected>(_onModeSelected);
    on<TerminalLockKeypadHidden>(_onKeypadHidden);
    on<TerminalLockPinDigitPressed>(_onPinDigitPressed);
    on<TerminalLockPinBackspacePressed>(_onPinBackspacePressed);
    on<TerminalLockPinCleared>(_onPinCleared);
    on<TerminalLockPinSubmitted>(_onPinSubmitted);
  }

  final List<Operator> _operators;
  final WalRepositoryPort _walRepository;
  final SessionContext _sessionContext;
  final PinLockoutBloc _lockoutBloc;
  final DualClock _clock;
  final PinHashVerifier _pinVerifier;

  Future<void> _onShiftRequested(
    TerminalLockShiftRequested event,
    Emitter<TerminalLockState> emit,
  ) async {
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
      emit(state.copyWith(isBusy: false, errorMessage: const Notice(NoticeCode.lockSaveFailed)));
    }
  }

  void _onModeSelected(TerminalLockModeSelected event, Emitter<TerminalLockState> emit) {
    if (state.isBusy) {
      return;
    }
    if (state.mode == event.mode && state.isKeypadVisible) {
      return;
    }
    emit(
      state.copyWith(
        mode: event.mode,
        isKeypadVisible: true,
        enteredPin: '',
        clearErrorMessage: true,
      ),
    );
  }

  void _onKeypadHidden(TerminalLockKeypadHidden event, Emitter<TerminalLockState> emit) {
    if (state.isBusy || !state.isKeypadVisible) {
      return;
    }
    emit(state.copyWith(isKeypadVisible: false, enteredPin: '', clearErrorMessage: true));
  }

  void _onPinDigitPressed(TerminalLockPinDigitPressed event, Emitter<TerminalLockState> emit) {
    if (state.isBusy ||
        _lockoutBloc.state.isKeypadLocked ||
        state.enteredPin.length >= TerminalLockState.requiredPinLength) {
      return;
    }
    final digit = event.digit;
    if (digit.length != 1 || digit.codeUnitAt(0) < 48 || digit.codeUnitAt(0) > 57) {
      return;
    }
    emit(state.copyWith(enteredPin: '${state.enteredPin}$digit', clearErrorMessage: true));
  }

  void _onPinBackspacePressed(
    TerminalLockPinBackspacePressed event,
    Emitter<TerminalLockState> emit,
  ) {
    if (state.isBusy || _lockoutBloc.state.isKeypadLocked || state.enteredPin.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        enteredPin: state.enteredPin.substring(0, state.enteredPin.length - 1),
        clearErrorMessage: true,
      ),
    );
  }

  void _onPinCleared(TerminalLockPinCleared event, Emitter<TerminalLockState> emit) {
    if (state.isBusy || _lockoutBloc.state.isKeypadLocked) {
      return;
    }
    emit(state.copyWith(enteredPin: '', clearErrorMessage: true));
  }

  Future<void> _onPinSubmitted(
    TerminalLockPinSubmitted event,
    Emitter<TerminalLockState> emit,
  ) async {
    if (state.isBusy || _lockoutBloc.state.isKeypadLocked) {
      return;
    }
    if (!state.isPinComplete) {
      emit(state.copyWith(errorMessage: const Notice(NoticeCode.unlockPinRequired)));
      return;
    }

    emit(state.copyWith(isBusy: true, clearErrorMessage: true));
    final pin = state.enteredPin;

    if (state.mode == TerminalLockMode.ownerUnlock) {
      await _handleOwnerUnlock(pin, emit);
      return;
    }
    await _handleSupervisorTakeover(pin, emit);
  }

  Future<void> _handleOwnerUnlock(String pin, Emitter<TerminalLockState> emit) async {
    Operator? activeOwner;
    for (final op in _operators) {
      if (op.isActive && op.id == state.shift.activeOperatorId) {
        activeOwner = op;
        break;
      }
    }

    if (activeOwner == null || !_pinVerifier(activeOwner, pin)) {
      final nextFailures = _lockoutBloc.state.consecutiveFailures + 1;
      _lockoutBloc.add(const PinLockoutFailedAttemptRecorded());
      final msg =
          PinLockoutPolicy.inlineWarningForFailures(nextFailures) ??
          const Notice(NoticeCode.ownerPinInvalid);
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: msg,
          shakeKey: state.shakeKey + 1,
        ),
      );
      return;
    }

    try {
      final resumedShift = state.shift.copyWith(status: ShiftStatus.open);
      await _walRepository.saveShiftSession(resumedShift);
      if (isClosed) {
        return;
      }
      _lockoutBloc.add(const PinLockoutSuccessRecorded());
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
    } on Object {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: const Notice(NoticeCode.shiftResumeFailed),
        ),
      );
    }
  }

  Future<void> _handleSupervisorTakeover(String pin, Emitter<TerminalLockState> emit) async {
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
      final nextFailures = _lockoutBloc.state.consecutiveFailures + 1;
      _lockoutBloc.add(const PinLockoutFailedAttemptRecorded());
      final msg = nonSupervisorMatch != null
          ? const Notice(NoticeCode.takeoverRoleRequired)
          : (PinLockoutPolicy.inlineWarningForFailures(nextFailures) ??
                const Notice(NoticeCode.supervisorPinInvalid));
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: msg,
          shakeKey: state.shakeKey + 1,
        ),
      );
      return;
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
        amountMinor: Money.zero(updatedShift.openingFloatMinor.currency),
        status: ExceptionStatus.resolved,
        resolvedBySupervisorId: supervisor.id,
        createdAtServerMs: nowServerMs,
        resolvedAtServerMs: nowServerMs,
      );

      await _walRepository.saveShiftSession(updatedShift);
      await _walRepository.saveExceptionEvent(auditEvent);
      if (isClosed) {
        return;
      }
      _lockoutBloc.add(const PinLockoutSuccessRecorded());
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
    } on Object {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          isBusy: false,
          enteredPin: '',
          errorMessage: const Notice(NoticeCode.takeoverFailed),
        ),
      );
    }
  }
}
