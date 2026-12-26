/// Immutable transaction row for Screen 05B Transaction History (`#74`).
class TransactionHistoryEntry {
  const TransactionHistoryEntry({
    required this.orderId,
    required this.rrn,
    required this.authCode,
    required this.maskedPan,
    required this.railLabel,
    required this.statusLabel,
    required this.amountMinor,
    required this.timestampLabel,
  });

  final String orderId;
  final String rrn;
  final String authCode;
  final String maskedPan;
  final String railLabel;
  final String statusLabel;
  final int amountMinor;
  final String timestampLabel;

  /// Pure search and status filter matching Order ID, RRN, Auth Code, or last-4.
  bool matches({required String query, required String statusFilter}) {
    if (statusFilter != 'All' && statusLabel != statusFilter) {
      return false;
    }
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return true;
    }
    return orderId.toLowerCase().contains(normalized) ||
        rrn.toLowerCase().contains(normalized) ||
        authCode.toLowerCase().contains(normalized) ||
        maskedPan.toLowerCase().contains(normalized);
  }
}
