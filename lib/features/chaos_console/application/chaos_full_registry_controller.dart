import 'package:aegistill_mpos/features/chaos_console/application/chaos_sandbox_reset_result.dart';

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

  int clearAllFaults() {
    final count = _armedFaults.length;
    _armedFaults.clear();
    return count;
  }

  ChaosSandboxResetResult resetSandboxDb() {
    final cleared = clearAllFaults();
    _ledgerHeadSequence = 0;
    return ChaosSandboxResetResult(
      disarmedFaultCount: cleared,
      halReset: true,
      ledgerHeadSequence: _ledgerHeadSequence,
    );
  }
}
