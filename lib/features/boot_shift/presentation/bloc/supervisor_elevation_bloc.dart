import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_event.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';

export 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_event.dart';
export 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_state.dart';

class SupervisorElevationBloc extends Bloc<SupervisorElevationEvent, SupervisorElevationState> {
  SupervisorElevationBloc({
    required List<Operator> operators,
    required List<StructuredReasonCode> allowedReasonCodes,
    required PinLockoutBloc lockoutBloc,
    SupervisorRefundBounds? refundBounds,
    bool requiresVelocityReauth = false,
    PinHashVerifier? pinVerifier,
  }) : _operators = List<Operator>.unmodifiable(operators),
       _lockoutBloc = lockoutBloc,
       _pinVerifier = pinVerifier ?? defaultVerifyPinHash,
       super(
         SupervisorElevationState(
           allowedReasonCodes: List<StructuredReasonCode>.unmodifiable(allowedReasonCodes),
           refundBounds: refundBounds,
           refundAmountMinor: refundBounds?.initialAmountMinor,
           requiresVelocityReauth: requiresVelocityReauth,
         ),
       ) {
    on<SupervisorElevationReasonCodeSelected>(_onReasonCodeSelected);
    on<SupervisorElevationRefundAmountChanged>(_onRefundAmountChanged);
    on<SupervisorElevationVelocityReauthChanged>(_onVelocityReauthChanged);
    on<SupervisorElevationPinDigitPressed>(_onPinDigitPressed);
    on<SupervisorElevationPinBackspacePressed>(_onPinBackspacePressed);
    on<SupervisorElevationPinCleared>(_onPinCleared);
    on<SupervisorElevationSubmitted>(_onSubmitted);
  }

  final List<Operator> _operators;
  final PinLockoutBloc _lockoutBloc;
  final PinHashVerifier _pinVerifier;

  void _onReasonCodeSelected(
    SupervisorElevationReasonCodeSelected event,
    Emitter<SupervisorElevationState> emit,
  ) {
    if (!state.allowedReasonCodes.contains(event.code)) {
      return;
    }
    emit(state.copyWith(selectedReasonCode: event.code, clearErrorMessage: true));
  }

  void _onRefundAmountChanged(
    SupervisorElevationRefundAmountChanged event,
    Emitter<SupervisorElevationState> emit,
  ) {
    final bounds = state.refundBounds;
    if (bounds == null) {
      return;
    }
    if (!bounds.isWithinBounds(event.amountMinor)) {
      emit(
        state.copyWith(
          refundAmountMinor: event.amountMinor,
          errorMessage: Notice(
            NoticeCode.refundOutOfRange,
            amount: Money(bounds.maxRefundableMinor, _lockoutBloc.currency),
          ),
        ),
      );
      return;
    }
    emit(state.copyWith(refundAmountMinor: event.amountMinor, clearErrorMessage: true));
  }

  void _onVelocityReauthChanged(
    SupervisorElevationVelocityReauthChanged event,
    Emitter<SupervisorElevationState> emit,
  ) {
    emit(state.copyWith(velocityReauthConfirmed: event.confirmed, clearErrorMessage: true));
  }

  void _onPinDigitPressed(
    SupervisorElevationPinDigitPressed event,
    Emitter<SupervisorElevationState> emit,
  ) {
    if (_lockoutBloc.state.isKeypadLocked ||
        state.enteredPin.length >= SupervisorElevationState.requiredPinLength) {
      return;
    }
    final digit = event.digit;
    if (digit.length != 1 || digit.codeUnitAt(0) < 48 || digit.codeUnitAt(0) > 57) {
      return;
    }
    emit(state.copyWith(enteredPin: '${state.enteredPin}$digit', clearErrorMessage: true));
  }

  void _onPinBackspacePressed(
    SupervisorElevationPinBackspacePressed event,
    Emitter<SupervisorElevationState> emit,
  ) {
    if (_lockoutBloc.state.isKeypadLocked || state.enteredPin.isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        enteredPin: state.enteredPin.substring(0, state.enteredPin.length - 1),
        clearErrorMessage: true,
      ),
    );
  }

  void _onPinCleared(SupervisorElevationPinCleared event, Emitter<SupervisorElevationState> emit) {
    if (_lockoutBloc.state.isKeypadLocked) {
      return;
    }
    emit(state.copyWith(enteredPin: '', clearErrorMessage: true));
  }

  void _onSubmitted(SupervisorElevationSubmitted event, Emitter<SupervisorElevationState> emit) {
    if (_lockoutBloc.state.isKeypadLocked) {
      return;
    }
    final reasonCode = state.selectedReasonCode;
    if (state.allowedReasonCodes.isNotEmpty && reasonCode == null) {
      emit(state.copyWith(errorMessage: const Notice(NoticeCode.reasonRequired)));
      return;
    }
    if (!state.isRefundValid) {
      emit(state.copyWith(errorMessage: const Notice(NoticeCode.refundInvalid)));
      return;
    }
    if (!state.isVelocitySatisfied) {
      emit(state.copyWith(errorMessage: const Notice(NoticeCode.cardActivityCheckRequired)));
      return;
    }
    if (!state.isPinComplete) {
      emit(state.copyWith(errorMessage: const Notice(NoticeCode.supervisorPinRequired)));
      return;
    }

    Operator? matchedSupervisor;
    Operator? matchedNonSupervisor;
    for (final op in _operators) {
      if (!op.isActive) {
        continue;
      }
      if (_pinVerifier(op, state.enteredPin)) {
        if (op.role == OperatorRole.supervisor) {
          matchedSupervisor = op;
          break;
        }
        matchedNonSupervisor = op;
      }
    }

    if (matchedSupervisor == null) {
      final nextFailures = _lockoutBloc.state.consecutiveFailures + 1;
      _lockoutBloc.add(const PinLockoutFailedAttemptRecorded());
      final msg = matchedNonSupervisor != null
          ? const Notice(NoticeCode.elevationRoleRequired)
          : (PinLockoutPolicy.inlineWarningForFailures(nextFailures) ??
                const Notice(NoticeCode.supervisorPinInvalid));
      emit(state.copyWith(enteredPin: '', errorMessage: msg, shakeKey: state.shakeKey + 1));
      return;
    }

    _lockoutBloc.add(const PinLockoutSuccessRecorded());
    final result = SupervisorElevationResult(
      supervisorId: matchedSupervisor.id,
      supervisorName: matchedSupervisor.displayName,
      reasonCode: reasonCode,
      refundAmountMinor: state.refundBounds == null ? null : state.refundAmountMinor,
      velocityReauthConfirmed: state.velocityReauthConfirmed,
    );
    emit(state.copyWith(enteredPin: '', clearErrorMessage: true, authorizedResult: result));
  }
}
