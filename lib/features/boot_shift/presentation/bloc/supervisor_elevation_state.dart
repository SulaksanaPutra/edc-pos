import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';

final class SupervisorElevationState extends Equatable {
  const SupervisorElevationState({
    required this.allowedReasonCodes,
    this.selectedReasonCode,
    this.refundBounds,
    this.refundAmountMinor,
    this.requiresVelocityReauth = false,
    this.velocityReauthConfirmed = false,
    this.enteredPin = '',
    this.errorMessage,
    this.shakeKey = 0,
    this.authorizedResult,
  });

  static const int requiredPinLength = 6;

  final List<StructuredReasonCode> allowedReasonCodes;
  final StructuredReasonCode? selectedReasonCode;
  final SupervisorRefundBounds? refundBounds;
  final int? refundAmountMinor;
  final bool requiresVelocityReauth;
  final bool velocityReauthConfirmed;
  final String enteredPin;
  final Notice? errorMessage;
  final int shakeKey;
  final SupervisorElevationResult? authorizedResult;

  bool get isPinComplete => enteredPin.length == requiredPinLength;

  bool get isRefundValid {
    final bounds = refundBounds;
    if (bounds == null) {
      return true;
    }
    final amount = refundAmountMinor;
    return amount != null && bounds.isWithinBounds(amount);
  }

  bool get isReasonSatisfied => allowedReasonCodes.isEmpty || selectedReasonCode != null;

  bool get isVelocitySatisfied => !requiresVelocityReauth || velocityReauthConfirmed;

  bool get canSubmit => isReasonSatisfied && isRefundValid && isVelocitySatisfied && isPinComplete;

  SupervisorElevationState copyWith({
    StructuredReasonCode? selectedReasonCode,
    int? refundAmountMinor,
    bool? velocityReauthConfirmed,
    String? enteredPin,
    Notice? errorMessage,
    bool clearErrorMessage = false,
    int? shakeKey,
    SupervisorElevationResult? authorizedResult,
  }) {
    return SupervisorElevationState(
      allowedReasonCodes: allowedReasonCodes,
      selectedReasonCode: selectedReasonCode ?? this.selectedReasonCode,
      refundBounds: refundBounds,
      refundAmountMinor: refundAmountMinor ?? this.refundAmountMinor,
      requiresVelocityReauth: requiresVelocityReauth,
      velocityReauthConfirmed: velocityReauthConfirmed ?? this.velocityReauthConfirmed,
      enteredPin: enteredPin ?? this.enteredPin,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      shakeKey: shakeKey ?? this.shakeKey,
      authorizedResult: authorizedResult ?? this.authorizedResult,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    allowedReasonCodes,
    selectedReasonCode,
    refundBounds,
    refundAmountMinor,
    requiresVelocityReauth,
    velocityReauthConfirmed,
    enteredPin,
    errorMessage,
    shakeKey,
    authorizedResult,
  ];
}
