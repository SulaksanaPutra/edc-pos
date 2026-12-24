/// Immutable result of a Tier 3 Chaos Graduation Matrix scenario (`#87`).
class ChaosGraduationScenarioResult {
  const ChaosGraduationScenarioResult({
    required this.failureModeId,
    required this.passed,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
    required this.summary,
  });

  final String failureModeId;
  final bool passed;
  final int totalDebitMinor;
  final int totalCreditMinor;
  final String summary;

  bool get ledgerBalanced => totalDebitMinor == totalCreditMinor;
}
