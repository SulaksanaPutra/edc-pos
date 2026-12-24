import 'package:aegistill_mpos/features/chaos_console/application/chaos_sandbox_reset_result.dart';

/// Staging-only full 15-fault registry with Clear All & Reset Sandbox DB (`#84`).
class ChaosFullRegistryController {
  ChaosFullRegistryController();

  static const List<String> all15FaultCodes = <String>[
    'chargeTimeout',
    'duplicateRetryRace',
    'outOfOrderPendingAfterPaid',
    'lateQrisWebhook',
    'earlyChipPull',
    'multiCardNfcClash',
    'jamPrinterPostApproval',
    'killAppBeforeEdcAck',
    'concurrentWalletSpendRace',
    'splitTenderLeg2Decline',
    'eodBatchMismatch',
    'clockSkewPlus2h',
    'rootedOrSimSwapSignal',
    'midFlightKycFreeze',
    'forcedAppUpdateMidPayment',
  ];

  final Set<String> _armedFaults = <String>{};
  int _ledgerHeadSequence = 0;

  Set<String> get armedFaults => Set<String>.unmodifiable(_armedFaults);
  int get ledgerHeadSequence => _ledgerHeadSequence;

  bool toggleFault(String faultCode, {required bool armed}) {
    if (!all15FaultCodes.contains(faultCode)) {
      return false;
    }
    if (armed) {
      _armedFaults.add(faultCode);
    } else {
      _armedFaults.remove(faultCode);
    }
    return true;
  }

  int advanceLedgerHead(int sequence) {
    return _ledgerHeadSequence = sequence;
  }

  /// Disarms all 15 fault latches immediately.
  int clearAllFaults() {
    final count = _armedFaults.length;
    _armedFaults.clear();
    return count;
  }

  /// Disarms all faults, resets ledger head to 0, and restores Kala Roastery seed.
  ChaosSandboxResetResult resetSandboxDb() {
    final cleared = clearAllFaults();
    _ledgerHeadSequence = 0;
    return ChaosSandboxResetResult(
      disarmedFaultCount: cleared,
      seedProfile: 'Kala Roastery',
      halReset: true,
      ledgerHeadSequence: _ledgerHeadSequence,
    );
  }
}
