class EodRailReconciliation {
  const EodRailReconciliation({
    required this.railLabel,
    required this.localWalMinor,
    required this.edcBatchMinor,
    required this.acquirerMinor,
    required this.missingRrns,
  });

  final String railLabel;
  final int localWalMinor;
  final int? edcBatchMinor;
  final int? acquirerMinor;
  final List<String> missingRrns;

  int get varianceMinor {
    final acq = acquirerMinor;
    if (acq != null) {
      final acqDelta = localWalMinor - acq;
      if (acqDelta != 0) {
        return acqDelta;
      }
    }
    final edc = edcBatchMinor;
    if (edc != null) {
      return localWalMinor - edc;
    }
    return 0;
  }
}
