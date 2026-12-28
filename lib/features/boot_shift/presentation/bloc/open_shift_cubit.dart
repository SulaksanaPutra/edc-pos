import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';

class OpenShiftCubit extends Cubit<OpenShiftState> {
  OpenShiftCubit({
    required WalRepositoryPort walRepository,
    required AttestationPort attestationPort,
    required DualClock dualClock,
    required OpenShiftTerminalIdentity initialIdentity,
    int? priorDropMinor,
    int nextBatchNumber = 1,
    OpenShiftPreFlightSnapshot? initialPreFlight,
    OpenShiftPeripheralSnapshot? initialPeripherals,
    PinHashVerifier? pinVerifier,
    void Function(ShiftSession shift)? onShiftOpened,
  }) : _walRepository = walRepository,
       _attestationPort = attestationPort,
       _dualClock = dualClock,
       _nextBatchNumber = nextBatchNumber,
       _pinVerifier = pinVerifier ?? defaultVerifyPinHash,
       _onShiftOpened = onShiftOpened,
       super(
         OpenShiftState(
           identity: initialIdentity,
           priorDropMinor: priorDropMinor,
           preFlight: initialPreFlight ?? const OpenShiftPreFlightSnapshot(),
           peripherals: initialPeripherals ?? const OpenShiftPeripheralSnapshot(),
         ),
       );

  final WalRepositoryPort _walRepository;
  final AttestationPort _attestationPort;
  final DualClock _dualClock;
  final int _nextBatchNumber;
  final PinHashVerifier _pinVerifier;
  final void Function(ShiftSession shift)? _onShiftOpened;

  Future<ShiftSession?> _closeIfGuestShift(ShiftSession? shift) async {
    if (shift == null ||
        shift.status == ShiftStatus.closed ||
        !shift.id.startsWith('guest-shift-')) {
      return shift;
    }
    await _walRepository.saveShiftSession(
      shift.copyWith(status: ShiftStatus.closed, closedAtServerMs: _dualClock.serverSyncedMs),
    );
    return null;
  }

  Future<void> initialize() async {
    emit(
      state.copyWith(
        isLoading: true,
        clearErrorMessage: true,
        preFlight: state.preFlight.copyWith(isChecking: true, clearFailureReason: true),
      ),
    );
    try {
      final config = await _walRepository.getTerminalConfig();
      final operators = await _walRepository.getActiveOperators();
      final activeShift = await _closeIfGuestShift(await _walRepository.getActiveShift());
      final hasActiveShift = activeShift != null && activeShift.status != ShiftStatus.closed;
      final unresolvedLegs = await _walRepository.getUnresolvedLegs();
      final latestEod = await _walRepository.getLatestEodReconciliation();
      final attestation = await _attestationPort.verifyIntegrity();

      final defaultFloat = config?.defaultFloatMinor ?? state.defaultFloatMinor;
      if (isClosed) return;
      final resolvedIdentity = config == null
          ? state.identity
          : OpenShiftTerminalIdentity(
              storeName: config.storeName,
              branchCode: config.branchCode,
              terminalId: config.terminalId,
            );

      emit(
        state.copyWith(
          identity: resolvedIdentity,
          operators: operators,
          selectedOperator: operators.isEmpty ? null : (state.selectedOperator ?? operators.first),
          defaultFloatMinor: defaultFloat,
          priorDropMinor: state.priorDropMinor ?? latestEod?.countedCashMinor,
          openingFloatMinor: defaultFloat,
          hasExistingActiveShift: hasActiveShift,
          errorMessage: hasActiveShift ? 'An active shift is already open on this terminal.' : null,
          clearErrorMessage: !hasActiveShift,
          isLoading: false,
          preFlight: state.preFlight.copyWith(
            isChecking: false,
            deviceTrusted: attestation.isDeviceTrusted,
            simBound: attestation.isSimBound,
            clockDriftMs: attestation.deviceClockDriftMs,
            unresolvedWalCount: unresolvedLegs.length,
            failureReason: attestation.failureReason,
          ),
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Unable to load terminal boot data. Please retry.',
          preFlight: state.preFlight.copyWith(isChecking: false),
        ),
      );
    }
  }

  Future<void> resyncClock() async {
    emit(
      state.copyWith(
        preFlight: state.preFlight.copyWith(isChecking: true, clearFailureReason: true),
        clearErrorMessage: true,
      ),
    );
    try {
      final attestation = await _attestationPort.verifyIntegrity();
      if (isClosed) return;
      final isTrusted = attestation.isDeviceTrusted && attestation.isSimBound;
      if (isTrusted) {
        _dualClock.syncServerTime(attestation.serverEpochMs);
      }
      emit(
        state.copyWith(
          preFlight: state.preFlight.copyWith(
            isChecking: false,
            deviceTrusted: attestation.isDeviceTrusted,
            simBound: attestation.isSimBound,
            clockDriftMs: isTrusted ? _dualClock.clockDriftMs : attestation.deviceClockDriftMs,
            failureReason: attestation.failureReason,
          ),
        ),
      );
    } on Object {
      if (isClosed) return;
      emit(
        state.copyWith(
          errorMessage: 'Unable to resync server clock. Please retry.',
          preFlight: state.preFlight.copyWith(isChecking: false),
        ),
      );
    }
  }

  void selectOperator(Operator operator) {
    emit(
      state.copyWith(
        selectedOperator: operator,
        enteredPin: '',
        clearPinError: true,
        clearErrorMessage: true,
      ),
    );
  }

  bool selectOperatorByBadgePayload(String rawPayload) {
    final trimmed = rawPayload.trim();
    final lower = trimmed.toLowerCase();
    var id = lower;
    const prefixes = <String>['pos:badge:', 'badge:', 'op:'];
    for (final prefix in prefixes) {
      if (lower.startsWith(prefix)) {
        id = lower.substring(prefix.length).trim();
        break;
      }
    }
    if (id.isNotEmpty) {
      for (final operator in state.operators) {
        if (operator.isActive && operator.id.toLowerCase() == id) {
          selectOperator(operator);
          return true;
        }
      }
    }
    emit(state.copyWith(errorMessage: 'Staff badge not recognized for this terminal.'));
    return false;
  }

  void selectDefaultFloat() {
    emit(state.copyWith(openingFloatMinor: state.defaultFloatMinor, clearErrorMessage: true));
  }

  void selectPriorDropFloat() {
    emit(state.copyWith(openingFloatMinor: state.effectivePriorDropMinor, clearErrorMessage: true));
  }

  bool setOpeningFloatMinor(int amountMinor) {
    if (amountMinor < 0) {
      emit(state.copyWith(errorMessage: 'Opening cash float cannot be negative.'));
      return false;
    }
    emit(state.copyWith(openingFloatMinor: amountMinor, clearErrorMessage: true));
    return true;
  }

  void appendDigit(String digit) {
    if (state.isPinPadLocked || state.enteredPin.length >= OpenShiftState.requiredPinLength) {
      return;
    }
    if (digit.length != 1 || digit.codeUnitAt(0) < 48 || digit.codeUnitAt(0) > 57) {
      return;
    }
    emit(state.copyWith(enteredPin: '${state.enteredPin}$digit', clearPinError: true));
  }

  void backspacePin() {
    if (state.isPinPadLocked || state.enteredPin.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        enteredPin: state.enteredPin.substring(0, state.enteredPin.length - 1),
        clearPinError: true,
      ),
    );
  }

  void clearPin() {
    if (state.isPinPadLocked) {
      return;
    }
    emit(state.copyWith(enteredPin: '', clearPinError: true));
  }

  void toggleRandomizeDigits() {
    final nextEnabled = !state.randomizeDigits;
    final nextSeed = nextEnabled
        ? (_dualClock.monotonicMs + state.shuffleSeed + 1)
        : state.shuffleSeed;
    emit(state.copyWith(randomizeDigits: nextEnabled, shuffleSeed: nextSeed));
  }

  Future<bool> submitOpenShift() async {
    final operator = state.selectedOperator;
    if (!state.canOpenShift || operator == null) {
      return false;
    }

    emit(state.copyWith(isSubmitting: true, clearPinError: true, clearErrorMessage: true));

    if (!_pinVerifier(operator, state.enteredPin)) {
      final attempts = state.pinAttemptsFailed + 1;
      emit(
        state.copyWith(
          isSubmitting: false,
          enteredPin: '',
          pinAttemptsFailed: attempts,
          shakeKey: state.shakeKey + 1,
          pinError: 'Invalid passcode. Attempt $attempts failed.',
        ),
      );
      return false;
    }

    try {
      final existingShift = await _closeIfGuestShift(await _walRepository.getActiveShift());
      if (isClosed) return false;
      if (existingShift != null && existingShift.status != ShiftStatus.closed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            hasExistingActiveShift: true,
            errorMessage: 'An active shift is already open on this terminal.',
          ),
        );
        return false;
      }

      final serverMs = _dualClock.serverSyncedMs;
      final monotonicMs = _dualClock.monotonicMs;
      final shift = ShiftSession(
        id: 'shift-${state.identity.terminalId}-$monotonicMs',
        terminalId: state.identity.terminalId,
        batchNumber: _nextBatchNumber,
        batchStatus: BatchStatus.open,
        ownerOperatorId: operator.id,
        activeOperatorId: operator.id,
        openingFloatMinor: state.openingFloatMinor,
        status: ShiftStatus.open,
        openedAtServerMs: serverMs,
        openedAtMonotonicMs: monotonicMs,
      );

      await _walRepository.saveShiftSession(shift);
      if (isClosed) return false;
      emit(
        state.copyWith(
          isSubmitting: false,
          enteredPin: '',
          pinAttemptsFailed: 0,
          committedShift: shift,
        ),
      );
      _onShiftOpened?.call(shift);
      return true;
    } on Object {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: 'Unable to open shift right now. Please retry.',
        ),
      );
      return false;
    }
  }
}
