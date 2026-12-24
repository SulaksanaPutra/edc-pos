/// Immutable double-entry ledger line for canonical 8-account CoA disclosure (`#77`).
class CoaLedgerLine {
  const CoaLedgerLine({
    required this.accountCode,
    required this.accountName,
    required this.debitMinor,
    required this.creditMinor,
  });

  final String accountCode;
  final String accountName;
  final int debitMinor;
  final int creditMinor;
}
