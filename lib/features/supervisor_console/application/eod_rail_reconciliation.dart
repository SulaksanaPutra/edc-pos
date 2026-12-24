/// Immutable per-rail 3-way EOD reconciliation row (`#78`).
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

  /// Net variance against the highest applicable external settlement source.
  int get varianceMinor {
    if (acquirerMinor != null) {
      return localWalMinor - (acquirerMinor ?? 0);
    }
    if (edcBatchMinor != null) {
      return localWalMinor - (edcBatchMinor ?? 0);
    }
    return 0;
  }
}
