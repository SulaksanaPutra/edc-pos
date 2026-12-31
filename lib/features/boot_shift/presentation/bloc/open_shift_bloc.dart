import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/application/staff_badge_parser.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_event.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
export 'package:pos/features/boot_shift/presentation/bloc/open_shift_event.dart';
export 'package:pos/features/boot_shift/presentation/bloc/open_shift_state.dart';

class OpenShiftBloc extends Bloc<OpenShiftEvent, OpenShiftState> {
  OpenShiftBloc({
    required WalRepositoryPort walRepository,
    required AttestationPort attestationPort,
    required DualClock dualClock,
    required OpenShiftTerminalIdentity initialIdentity,
    int? priorDropMinor,
    OpenShiftPreFlightSnapshot? initialPreFlight,
    OpenShiftPeripheralSnapshot? initialPeripherals,
    PinHashVerifier? pinVerifier,
    PinAttemptLog? attemptLog,
    void Function(ShiftSession shift)? onShiftOpened,
  }) : _walRepository = walRepository,
       _attestationPort = attestationPort,
       _dualClock = dualClock,
       _pinVerifier = pinVerifier ?? defaultVerifyPinHash,
       _attemptLog = attemptLog ?? PinAttemptLog(),
       _onShiftOpened = onShiftOpened,
       super(
         OpenShiftState(
           identity: initialIdentity,
           priorDropMinor: priorDropMinor,
           preFlight: initialPreFlight ?? const OpenShiftPreFlightSnapshot(),
           peripherals: initialPeripherals ?? const OpenShiftPeripheralSnapshot(),
         ),
       ) {
    on<OpenShiftInitialized>(_onInitialized);
    on<OpenShiftClockResyncRequested>(_onClockResyncRequested);
    on<OpenShiftOperatorSelected>(_onOperatorSelected);
    on<OpenShiftBadgePayloadScanned>(_onBadgePayloadScanned);
    on<OpenShiftDefaultFloatSelected>(_onDefaultFloatSelected);
    on<OpenShiftPriorDropFloatSelected>(_onPriorDropFloatSelected);
    on<OpenShiftOpeningFloatChanged>(_onOpeningFloatChanged);
    on<OpenShiftPinDigitPressed>(_onPinDigitPressed);
    on<OpenShiftPinBackspacePressed>(_onPinBackspacePressed);
    on<OpenShiftPinCleared>(_onPinCleared);
    on<OpenShiftRandomizeDigitsToggled>(_onRandomizeDigitsToggled);
    on<OpenShiftSubmitted>(_onSubmitted);
  }

  final WalRepositoryPort _walRepository;
  final AttestationPort _attestationPort;
  final DualClock _dualClock;
  final PinHashVerifier _pinVerifier;
  final PinAttemptLog _attemptLog;
  final void Function(ShiftSession shift)? _onShiftOpened;

  Future<ShiftSession?> _closeIfGuestShift(ShiftSession? shift) async {
    if (shift == null || shift.status == ShiftStatus.closed || !shift.isGuestShift) {
      return shift;
    }
    await _walRepository.saveShiftSession(
      shift.copyWith(status: ShiftStatus.closed, closedAtServerMs: _dualClock.serverSyncedMs),
    );
    return null;
  }

  Future<void> _onInitialized(OpenShiftInitialized event, Emitter<OpenShiftState> emit) async {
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

      final defaultFloat = config?.defaultFloatMinor.minor ?? state.defaultFloatMinor;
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
          priorDropMinor: state.priorDropMinor ?? latestEod?.countedCashMinor.minor,
          openingFloatMinor: defaultFloat,
          hasExistingActiveShift: hasActiveShift,
          errorMessage: hasActiveShift ? const Notice(NoticeCode.shiftAlreadyOpen) : null,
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
          errorMessage: const Notice(NoticeCode.bootDataFailed),
          preFlight: state.preFlight.copyWith(isChecking: false),
        ),
      );
    }
  }

  Future<void> _onClockResyncRequested(
    OpenShiftClockResyncRequested event,
    Emitter<OpenShiftState> emit,
  ) async {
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
          errorMessage: const Notice(NoticeCode.clockResyncFailed),
          preFlight: state.preFlight.copyWith(isChecking: false),
        ),
      );
    }
  }

  void _selectOperator(Operator operator, Emitter<OpenShiftState> emit) {
    emit(
      state.copyWith(
        selectedOperator: operator,
        enteredPin: '',
        clearPinError: true,
        clearErrorMessage: true,
      ),
    );
  }

  void _onOperatorSelected(OpenShiftOperatorSelected event, Emitter<OpenShiftState> emit) {
    _selectOperator(event.operator, emit);
  }

  void _onBadgePayloadScanned(OpenShiftBadgePayloadScanned event, Emitter<OpenShiftState> emit) {
    final matched = matchStaffBadgeOperator(event.rawPayload, state.operators);
    if (matched != null) return _selectOperator(matched, emit);
    emit(state.copyWith(errorMessage: const Notice(NoticeCode.badgeUnknown)));
  }

  void _onDefaultFloatSelected(OpenShiftDefaultFloatSelected event, Emitter<OpenShiftState> emit) {
    emit(state.copyWith(openingFloatMinor: state.defaultFloatMinor, clearErrorMessage: true));
  }

  void _onPriorDropFloatSelected(
    OpenShiftPriorDropFloatSelected event,
    Emitter<OpenShiftState> emit,
  ) {
    emit(state.copyWith(openingFloatMinor: state.effectivePriorDropMinor, clearErrorMessage: true));
  }

  void _onOpeningFloatChanged(OpenShiftOpeningFloatChanged event, Emitter<OpenShiftState> emit) {
    if (event.amountMinor < 0) {
      emit(state.copyWith(errorMessage: const Notice(NoticeCode.floatNegative)));
      return;
    }
    emit(state.copyWith(openingFloatMinor: event.amountMinor, clearErrorMessage: true));
  }

  void _onPinDigitPressed(OpenShiftPinDigitPressed event, Emitter<OpenShiftState> emit) {
    if (state.isPinPadLocked || state.enteredPin.length >= OpenShiftState.requiredPinLength) return;
    final digit = event.digit;
    if (digit.length != 1 || digit.codeUnitAt(0) < 48 || digit.codeUnitAt(0) > 57) return;
    emit(state.copyWith(enteredPin: '${state.enteredPin}$digit', clearPinError: true));
  }

  void _onPinBackspacePressed(OpenShiftPinBackspacePressed event, Emitter<OpenShiftState> emit) {
    if (state.isPinPadLocked || state.enteredPin.isEmpty) return;
    emit(
      state.copyWith(
        enteredPin: state.enteredPin.substring(0, state.enteredPin.length - 1),
        clearPinError: true,
      ),
    );
  }

  void _onPinCleared(OpenShiftPinCleared event, Emitter<OpenShiftState> emit) {
    if (state.isPinPadLocked) return;
    emit(state.copyWith(enteredPin: '', clearPinError: true));
  }

  void _onRandomizeDigitsToggled(
    OpenShiftRandomizeDigitsToggled event,
    Emitter<OpenShiftState> emit,
  ) {
    final nextEnabled = !state.randomizeDigits;
    final nextSeed = nextEnabled
        ? (_dualClock.monotonicMs + state.shuffleSeed + 1)
        : state.shuffleSeed;
    emit(state.copyWith(randomizeDigits: nextEnabled, shuffleSeed: nextSeed));
  }

  void _rejectSubmission(Emitter<OpenShiftState> emit, NoticeCode code) =>
      emit(state.copyWith(isSubmitting: false, errorMessage: Notice(code)));

  Future<void> _onSubmitted(OpenShiftSubmitted event, Emitter<OpenShiftState> emit) async {
    final operator = state.selectedOperator;
    if (!state.canOpenShift || operator == null) return;

    emit(state.copyWith(isSubmitting: true, clearPinError: true, clearErrorMessage: true));

    final pinError = _attemptLog.check(
      PinAttemptScope.staff,
      nowMonotonicMs: _dualClock.monotonicMs,
      isCorrect: () => _pinVerifier(operator, state.enteredPin),
    );
    if (pinError != null) {
      emit(
        state.copyWith(
          isSubmitting: false,
          enteredPin: '',
          pinAttemptsFailed: _attemptLog.read(PinAttemptScope.staff).failures,
          shakeKey: state.shakeKey + 1,
          pinError: pinError,
        ),
      );
      return;
    }

    try {
      final existingShift = await _closeIfGuestShift(await _walRepository.getActiveShift());
      if (isClosed) return;
      if (existingShift != null && existingShift.status != ShiftStatus.closed) {
        emit(state.copyWith(hasExistingActiveShift: true));
        return _rejectSubmission(emit, NoticeCode.shiftAlreadyOpen);
      }

      final config = await _walRepository.getTerminalConfig();
      if (isClosed) return;
      if (config == null) return _rejectSubmission(emit, NoticeCode.storeSettingsMissing);

      final nextBatchNumber = await _walRepository.getNextBatchNumber();
      if (isClosed) return;
      final serverMs = _dualClock.serverSyncedMs;
      final monotonicMs = _dualClock.monotonicMs;
      final shift = ShiftSession(
        id: 'shift-${state.identity.terminalId}-$serverMs',
        terminalId: state.identity.terminalId,
        batchNumber: nextBatchNumber,
        batchStatus: BatchStatus.open,
        ownerOperatorId: operator.id,
        activeOperatorId: operator.id,
        openingFloatMinor: Money(state.openingFloatMinor, config.moneySettings.currency),
        status: ShiftStatus.open,
        openedAtServerMs: serverMs,
        openedAtMonotonicMs: monotonicMs,
      );

      await _walRepository.saveShiftSession(shift);
      if (isClosed) return;
      emit(
        state.copyWith(
          isSubmitting: false,
          enteredPin: '',
          pinAttemptsFailed: 0,
          committedShift: shift,
        ),
      );
      _onShiftOpened?.call(shift);
    } on Object {
      if (isClosed) return;
      _rejectSubmission(emit, NoticeCode.shiftOpenFailed);
    }
  }
}
