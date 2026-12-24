import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Controller for `SupervisorElevationModal` enforcing `role == supervisor` RBAC,
/// [StructuredReasonCode] selection, integer IDR [SupervisorRefundBounds],
/// velocity re-auth confirmation, and unified 01D monotonic lockout escalation.
class SupervisorElevationCubit extends Cubit<SupervisorElevationState> {
  SupervisorElevationCubit({
    required List<Operator> operators,
    required List<StructuredReasonCode> allowedReasonCodes,
    required PinLockoutCubit lockoutCubit,
    SupervisorRefundBounds? refundBounds,
    bool requiresVelocityReauth = false,
    PinHashVerifier? pinVerifier,
  }) : assert(allowedReasonCodes.isNotEmpty, 'allowedReasonCodes must not be empty'),
       _operators = List<Operator>.unmodifiable(operators),
       _lockoutCubit = lockoutCubit,
       _pinVerifier = pinVerifier ?? defaultVerifyPinHash,
       super(
         SupervisorElevationState(
           allowedReasonCodes: List<StructuredReasonCode>.unmodifiable(allowedReasonCodes),
           refundBounds: refundBounds,
           refundAmountMinor: refundBounds?.initialAmountMinor,
           requiresVelocityReauth: requiresVelocityReauth,
         ),
       );

  final List<Operator> _operators;
  final PinLockoutCubit _lockoutCubit;
  final PinHashVerifier _pinVerifier;

  void selectReasonCode(StructuredReasonCode code) {
    if (!state.allowedReasonCodes.contains(code)) {
      return;
    }
    emit(state.copyWith(selectedReasonCode: code, clearErrorMessage: true));
  }

  void setRefundAmountMinor(int amountMinor) {
    final bounds = state.refundBounds;
    if (bounds == null) {
      return;
    }
    if (!bounds.isWithinBounds(amountMinor)) {
      emit(
        state.copyWith(
          refundAmountMinor: amountMinor,
          errorMessage: 'Refund amount must be between Rp 1 and Rp ${bounds.maxRefundableMinor}.',
        ),
      );
      return;
    }
    emit(state.copyWith(refundAmountMinor: amountMinor, clearErrorMessage: true));
  }

  void setVelocityReauthConfirmed({required bool confirmed}) {
    emit(state.copyWith(velocityReauthConfirmed: confirmed, clearErrorMessage: true));
  }

  void appendDigit(String digit) {
    if (_lockoutCubit.state.isKeypadLocked ||
        state.enteredPin.length >= SupervisorElevationState.requiredPinLength) {
      return;
    }
    if (digit.length != 1 || digit.codeUnitAt(0) < 48 || digit.codeUnitAt(0) > 57) {
      return;
    }
    emit(state.copyWith(enteredPin: '${state.enteredPin}$digit', clearErrorMessage: true));
  }

  void backspace() {
    if (_lockoutCubit.state.isKeypadLocked || state.enteredPin.isEmpty) {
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
    if (_lockoutCubit.state.isKeypadLocked) {
      return;
    }
    emit(state.copyWith(enteredPin: '', clearErrorMessage: true));
  }

  /// Validates all preconditions and authorizes strictly against active
  /// `OperatorRole.supervisor` operators, escalating failures into [PinLockoutCubit].
  SupervisorElevationResult? submit() {
    if (_lockoutCubit.state.isKeypadLocked) {
      return null;
    }
    final reasonCode = state.selectedReasonCode;
    if (reasonCode == null) {
      emit(state.copyWith(errorMessage: 'Select a structured reason code to continue.'));
      return null;
    }
    if (!state.isRefundValid) {
      emit(
        state.copyWith(
          errorMessage: 'Refund amount must be greater than 0 and within the refundable limit.',
        ),
      );
      return null;
    }
    if (!state.isVelocitySatisfied) {
      emit(
        state.copyWith(
          errorMessage: 'Confirm velocity suspicion re-authentication before authorizing.',
        ),
      );
      return null;
    }
    if (!state.isPinComplete) {
      emit(state.copyWith(errorMessage: 'Enter a 6-digit supervisor PIN.'));
      return null;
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
      _lockoutCubit.recordFailedAttempt();
      final msg = matchedNonSupervisor != null
          ? 'Supervisor role required. Cashier credentials cannot authorize this action.'
          : (_lockoutCubit.state.inlineWarning ?? 'Invalid supervisor PIN.');
      emit(state.copyWith(enteredPin: '', errorMessage: msg, shakeKey: state.shakeKey + 1));
      return null;
    }

    _lockoutCubit.recordSuccess();
    final result = SupervisorElevationResult(
      supervisorId: matchedSupervisor.id,
      supervisorName: matchedSupervisor.displayName,
      reasonCode: reasonCode,
      refundAmountMinor: state.refundBounds == null ? null : state.refundAmountMinor,
      velocityReauthConfirmed: state.velocityReauthConfirmed,
    );
    emit(state.copyWith(enteredPin: '', clearErrorMessage: true, authorizedResult: result));
    return result;
  }
}
