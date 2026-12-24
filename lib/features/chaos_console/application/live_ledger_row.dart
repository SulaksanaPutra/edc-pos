/// Immutable live double-entry WAL row for Screen 06B (`#86`).
class LiveLedgerRow {
  const LiveLedgerRow({
    required this.sequence,
    required this.accountCode,
    required this.accountName,
    required this.debitMinor,
    required this.creditMinor,
    required this.entryHashPrefix,
  });

  final int sequence;
  final String accountCode;
  final String accountName;
  final int debitMinor;
  final int creditMinor;
  final String entryHashPrefix;
}
