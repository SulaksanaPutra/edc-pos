/// Immutable result of a Tier 3 Part 2 Chaos Graduation scenario (`#88`).
class Tier3Part2ScenarioReport {
  const Tier3Part2ScenarioReport({
    required this.failureModeId,
    required this.passed,
    required this.totalDebitMinor,
    required this.totalCreditMinor,
    required this.invariantVerified,
  });

  final String failureModeId;
  final bool passed;
  final int totalDebitMinor;
  final int totalCreditMinor;
  final String invariantVerified;

  bool get ledgerBalanced => totalDebitMinor == totalCreditMinor;
}
