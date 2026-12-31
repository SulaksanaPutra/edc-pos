import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/ports/receipt_printer_port.dart';

final class OpenShiftTerminalIdentity extends Equatable {
  const OpenShiftTerminalIdentity({
    required this.storeName,
    required this.branchCode,
    required this.terminalId,
  });

  final String storeName;
  final String branchCode;
  final String terminalId;

  @override
  List<Object?> get props => <Object?>[storeName, branchCode, terminalId];
}

final class OpenShiftPreFlightSnapshot extends Equatable {
  const OpenShiftPreFlightSnapshot({
    this.isChecking = false,
    this.deviceTrusted = true,
    this.simBound = true,
    this.clockDriftMs = 0,
    this.unresolvedWalCount = 0,
    this.attestationTtlHours = 24,
    this.failureReason,
  });

  static const int maxClockDriftMs = 2000;

  final bool isChecking;
  final bool deviceTrusted;
  final bool simBound;
  final int clockDriftMs;
  final int unresolvedWalCount;
  final int attestationTtlHours;
  final String? failureReason;

  bool get isAttestationFatal => !isChecking && (!deviceTrusted || !simBound);
  bool get isClockSkewBlocked => !isChecking && clockDriftMs.abs() > maxClockDriftMs;
  bool get isWalDirty => !isChecking && unresolvedWalCount > 0;
  bool get allChecksPassed =>
      !isChecking && deviceTrusted && simBound && !isClockSkewBlocked && !isWalDirty;

  OpenShiftPreFlightSnapshot copyWith({
    bool? isChecking,
    bool? deviceTrusted,
    bool? simBound,
    int? clockDriftMs,
    int? unresolvedWalCount,
    int? attestationTtlHours,
    String? failureReason,
    bool clearFailureReason = false,
  }) {
    return OpenShiftPreFlightSnapshot(
      isChecking: isChecking ?? this.isChecking,
      deviceTrusted: deviceTrusted ?? this.deviceTrusted,
      simBound: simBound ?? this.simBound,
      clockDriftMs: clockDriftMs ?? this.clockDriftMs,
      unresolvedWalCount: unresolvedWalCount ?? this.unresolvedWalCount,
      attestationTtlHours: attestationTtlHours ?? this.attestationTtlHours,
      failureReason: clearFailureReason ? null : (failureReason ?? this.failureReason),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    isChecking,
    deviceTrusted,
    simBound,
    clockDriftMs,
    unresolvedWalCount,
    attestationTtlHours,
    failureReason,
  ];
}

final class OpenShiftPeripheralSnapshot extends Equatable {
  const OpenShiftPeripheralSnapshot({
    this.edcConnected = true,
    this.edcModel = 'PAX A920',
    this.printerStatus = PrinterStatus.paperOk,
    this.printerModel = 'ESC/POS',
  });

  final bool edcConnected;
  final String edcModel;
  final PrinterStatus printerStatus;
  final String printerModel;

  bool get isPrinterReady => printerStatus == PrinterStatus.paperOk;

  @override
  List<Object?> get props => <Object?>[edcConnected, edcModel, printerStatus, printerModel];
}

final class OpenShiftState extends Equatable {
  const OpenShiftState({
    required this.identity,
    this.preFlight = const OpenShiftPreFlightSnapshot(),
    this.peripherals = const OpenShiftPeripheralSnapshot(),
    this.operators = const <Operator>[],
    this.selectedOperator,
    this.defaultFloatMinor = 0,
    this.priorDropMinor,
    this.openingFloatMinor = 0,
    this.enteredPin = '',
    this.pinError,
    this.pinAttemptsFailed = 0,
    this.shakeKey = 0,
    this.randomizeDigits = false,
    this.shuffleSeed = 1,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.committedShift,
    this.hasExistingActiveShift = false,
  });

  static const int requiredPinLength = 6;

  final OpenShiftTerminalIdentity identity;
  final OpenShiftPreFlightSnapshot preFlight;
  final OpenShiftPeripheralSnapshot peripherals;
  final List<Operator> operators;
  final Operator? selectedOperator;
  final int defaultFloatMinor;
  final int? priorDropMinor;
  final int openingFloatMinor;
  final String enteredPin;
  final Notice? pinError;
  final int pinAttemptsFailed;
  final int shakeKey;
  final bool randomizeDigits;
  final int shuffleSeed;
  final bool isLoading;
  final bool isSubmitting;
  final Notice? errorMessage;
  final ShiftSession? committedShift;
  final bool hasExistingActiveShift;

  int get effectivePriorDropMinor => priorDropMinor ?? defaultFloatMinor;
  bool get isPinComplete => enteredPin.length == requiredPinLength;
  bool get isPinPadLocked => preFlight.isAttestationFatal || preFlight.isClockSkewBlocked;
  bool get canResumeShift => hasExistingActiveShift && !preFlight.isChecking && !isPinPadLocked;
  bool get canProceedToPin =>
      preFlight.allChecksPassed &&
      !hasExistingActiveShift &&
      selectedOperator != null &&
      openingFloatMinor >= 0 &&
      !isSubmitting &&
      !isLoading;
  bool get canOpenShift => canProceedToPin && isPinComplete;

  OpenShiftState copyWith({
    OpenShiftTerminalIdentity? identity,
    OpenShiftPreFlightSnapshot? preFlight,
    OpenShiftPeripheralSnapshot? peripherals,
    List<Operator>? operators,
    Operator? selectedOperator,
    int? defaultFloatMinor,
    int? priorDropMinor,
    int? openingFloatMinor,
    String? enteredPin,
    Notice? pinError,
    int? pinAttemptsFailed,
    int? shakeKey,
    bool? randomizeDigits,
    int? shuffleSeed,
    bool? isLoading,
    bool? isSubmitting,
    Notice? errorMessage,
    ShiftSession? committedShift,
    bool? hasExistingActiveShift,
    bool clearPinError = false,
    bool clearErrorMessage = false,
    bool clearCommittedShift = false,
  }) {
    return OpenShiftState(
      identity: identity ?? this.identity,
      preFlight: preFlight ?? this.preFlight,
      peripherals: peripherals ?? this.peripherals,
      operators: operators ?? this.operators,
      selectedOperator: selectedOperator ?? this.selectedOperator,
      defaultFloatMinor: defaultFloatMinor ?? this.defaultFloatMinor,
      priorDropMinor: priorDropMinor ?? this.priorDropMinor,
      openingFloatMinor: openingFloatMinor ?? this.openingFloatMinor,
      enteredPin: enteredPin ?? this.enteredPin,
      pinError: clearPinError ? null : (pinError ?? this.pinError),
      pinAttemptsFailed: pinAttemptsFailed ?? this.pinAttemptsFailed,
      shakeKey: shakeKey ?? this.shakeKey,
      randomizeDigits: randomizeDigits ?? this.randomizeDigits,
      shuffleSeed: shuffleSeed ?? this.shuffleSeed,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      committedShift: clearCommittedShift ? null : (committedShift ?? this.committedShift),
      hasExistingActiveShift: hasExistingActiveShift ?? this.hasExistingActiveShift,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    identity,
    preFlight,
    peripherals,
    operators,
    selectedOperator,
    defaultFloatMinor,
    priorDropMinor,
    openingFloatMinor,
    enteredPin,
    pinError,
    pinAttemptsFailed,
    shakeKey,
    randomizeDigits,
    shuffleSeed,
    isLoading,
    isSubmitting,
    errorMessage,
    committedShift,
    hasExistingActiveShift,
  ];
}
