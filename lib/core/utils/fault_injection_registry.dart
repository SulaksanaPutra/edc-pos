import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;

/// High-level grouping of ADR-0004 runtime-injectable chaos faults.
enum ChaosFaultCategory { networkAndApi, hardwareHal, ledgerAndConcurrency, securityAndTime }

/// All 15 ADR-0004 / Spec 06 runtime-injectable chaos fault hooks.
///
/// The first 14 match Spec 06's four groups; [forcedAppUpdateMidPayment]
/// is the 15th fault added by ADR-0004.
enum ChaosFaultId {
  // Network & API Faults (Spec 06)
  chargeTimeoutUnknownOutcome(
    category: ChaosFaultCategory.networkAndApi,
    code: 'NET_CHARGE_TIMEOUT',
    label: 'Inject Charge Timeout (Unknown Outcome)',
  ),
  duplicateRetry(
    category: ChaosFaultCategory.networkAndApi,
    code: 'NET_DUPLICATE_RETRY',
    label: 'Fire Duplicate Retry',
  ),
  outOfOrderPendingAfterPaid(
    category: ChaosFaultCategory.networkAndApi,
    code: 'NET_OUT_OF_ORDER_PENDING',
    label: 'Send Out-of-Order PENDING after PAID',
  ),
  delayedQrisWebhookPostExpiry(
    category: ChaosFaultCategory.networkAndApi,
    code: 'NET_LATE_QRIS_WEBHOOK',
    label: 'Delay QRIS Webhook (+15s Post-Expiry)',
  ),

  // Hardware Faults — Simulated HAL (Spec 06)
  earlyChipPull(
    category: ChaosFaultCategory.hardwareHal,
    code: 'HAL_EARLY_CHIP_PULL',
    label: 'Trigger Early Chip Pull',
  ),
  multiCardNfcClash(
    category: ChaosFaultCategory.hardwareHal,
    code: 'HAL_NFC_CLASH',
    label: 'Simulate Multi-Card NFC Clash',
  ),
  jamPrinterPostApproval(
    category: ChaosFaultCategory.hardwareHal,
    code: 'HAL_PRINTER_JAM',
    label: 'Jam Printer Post-Approval',
  ),
  killAppBeforeEdcAck(
    category: ChaosFaultCategory.hardwareHal,
    code: 'HAL_HARD_CRASH_BEFORE_ACK',
    label: 'Kill App Before EDC Ack (Hard Crash)',
  ),

  // Ledger & Concurrency Faults (Spec 06)
  concurrentWalletSpendRace(
    category: ChaosFaultCategory.ledgerAndConcurrency,
    code: 'LEDGER_WALLET_RACE',
    label: 'Simulate Concurrent Wallet Spend Race',
  ),
  splitTenderLeg2Decline(
    category: ChaosFaultCategory.ledgerAndConcurrency,
    code: 'LEDGER_SPLIT_LEG2_DECLINE',
    label: 'Inject Split-Tender Leg 2 Decline',
  ),
  eodBatchCountMismatch(
    category: ChaosFaultCategory.ledgerAndConcurrency,
    code: 'LEDGER_EOD_BATCH_MISMATCH',
    label: 'Trigger EOD Batch Count Mismatch',
  ),

  // Security & Time Faults (Spec 06 + ADR-0004)
  skewDeviceClock(
    category: ChaosFaultCategory.securityAndTime,
    code: 'SEC_CLOCK_SKEW',
    label: 'Skew Device Clock (+2 Hours)',
  ),
  rootedDeviceSimSwap(
    category: ChaosFaultCategory.securityAndTime,
    code: 'SEC_ROOTED_SIM_SWAP',
    label: 'Simulate Rooted Device / SIM Swap',
  ),
  midFlightKycFreeze(
    category: ChaosFaultCategory.securityAndTime,
    code: 'SEC_KYC_FREEZE',
    label: 'Trigger Mid-Flight KYC Freeze',
  ),
  forcedAppUpdateMidPayment(
    category: ChaosFaultCategory.securityAndTime,
    code: 'SEC_FORCED_APP_UPDATE',
    label: 'Forced App Update Mid-Payment',
  );

  const ChaosFaultId({required this.category, required this.code, required this.label});

  final ChaosFaultCategory category;
  final String code;
  final String label;
}

/// Staging-only registry holding deterministic arm/clear/reset state for all
/// 15 ADR-0004 runtime-injectable faults.
///
/// Must never be transitively imported by `lib/main_production.dart` (SEC-01).
class FaultInjectionRegistry {
  FaultInjectionRegistry({Iterable<ChaosFaultId> initialFaults = const []}) {
    _armed.addAll(initialFaults);
  }

  /// Compile-time flag indicating whether chaos mode is enabled in this build.
  static const bool isChaosBuildEnabled = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');

  final Set<ChaosFaultId> _armed = <ChaosFaultId>{};
  final StreamController<Set<ChaosFaultId>> _changesController =
      StreamController<Set<ChaosFaultId>>.broadcast();

  /// Read-only snapshot of currently armed faults.
  Set<ChaosFaultId> get activeFaults => Set<ChaosFaultId>.unmodifiable(_armed);

  /// Total number of currently armed faults.
  int get activeCount => _armed.length;

  /// All 15 ADR-0004 fault definitions.
  List<ChaosFaultId> get allFaults => ChaosFaultId.values;

  /// Broadcast stream emitting an unmodifiable snapshot whenever state changes.
  Stream<Set<ChaosFaultId>> get changes => _changesController.stream;

  /// Returns `true` if [fault] is currently armed.
  bool isArmed(ChaosFaultId fault) => _armed.contains(fault);

  /// Returns all faults belonging to [category].
  List<ChaosFaultId> faultsByCategory(ChaosFaultCategory category) => ChaosFaultId.values
      .where((ChaosFaultId fault) => fault.category == category)
      .toList(growable: false);

  /// Deterministically arms [fault].
  void arm(ChaosFaultId fault) {
    if (_armed.add(fault)) {
      _emitChange();
    }
  }

  /// Deterministically clears [fault].
  void clear(ChaosFaultId fault) {
    if (_armed.remove(fault)) {
      _emitChange();
    }
  }

  /// Toggles [fault] between armed and cleared.
  void toggle(ChaosFaultId fault) {
    if (_armed.contains(fault)) {
      clear(fault);
    } else {
      arm(fault);
    }
  }

  /// Arms or clears [fault] explicitly.
  void setArmed(ChaosFaultId fault, {required bool enabled}) {
    if (enabled) {
      arm(fault);
    } else {
      clear(fault);
    }
  }

  /// Clears all armed faults and resets registry state to idle.
  void reset() {
    if (_armed.isEmpty) {
      return;
    }
    _armed.clear();
    _emitChange();
  }

  // Typed convenience accessors for the 15 ADR-0004 faults.
  bool get hasChargeTimeoutUnknownOutcome => isArmed(ChaosFaultId.chargeTimeoutUnknownOutcome);
  bool get hasDuplicateRetry => isArmed(ChaosFaultId.duplicateRetry);
  bool get hasOutOfOrderPendingAfterPaid => isArmed(ChaosFaultId.outOfOrderPendingAfterPaid);
  bool get hasDelayedQrisWebhookPostExpiry => isArmed(ChaosFaultId.delayedQrisWebhookPostExpiry);
  bool get hasEarlyChipPull => isArmed(ChaosFaultId.earlyChipPull);
  bool get hasMultiCardNfcClash => isArmed(ChaosFaultId.multiCardNfcClash);
  bool get hasJamPrinterPostApproval => isArmed(ChaosFaultId.jamPrinterPostApproval);
  bool get hasKillAppBeforeEdcAck => isArmed(ChaosFaultId.killAppBeforeEdcAck);
  bool get hasConcurrentWalletSpendRace => isArmed(ChaosFaultId.concurrentWalletSpendRace);
  bool get hasSplitTenderLeg2Decline => isArmed(ChaosFaultId.splitTenderLeg2Decline);
  bool get hasEodBatchCountMismatch => isArmed(ChaosFaultId.eodBatchCountMismatch);
  bool get hasSkewDeviceClock => isArmed(ChaosFaultId.skewDeviceClock);
  bool get hasRootedDeviceSimSwap => isArmed(ChaosFaultId.rootedDeviceSimSwap);
  bool get hasMidFlightKycFreeze => isArmed(ChaosFaultId.midFlightKycFreeze);
  bool get hasForcedAppUpdateMidPayment => isArmed(ChaosFaultId.forcedAppUpdateMidPayment);

  /// Closes the internal change stream controller.
  Future<void> dispose() async {
    await _changesController.close();
  }

  void _emitChange() {
    if (!_changesController.isClosed) {
      _changesController.add(activeFaults);
    }
  }
}
