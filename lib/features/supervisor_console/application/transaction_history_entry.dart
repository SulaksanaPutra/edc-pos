import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';

final class TransactionHistoryEntry {
  const TransactionHistoryEntry({
    required this.orderId,
    required this.rrn,
    required this.authCode,
    required this.maskedPan,
    required this.paymentMethod,
    required this.status,
    required this.amountMinor,
    this.timestampLabel,
  });

  final String orderId;
  final String rrn;
  final String authCode;
  final String maskedPan;
  final PaymentMethodKind paymentMethod;
  final TransactionStatus status;
  final int amountMinor;
  final String? timestampLabel;

  bool matches({required String query, TransactionStatus? statusFilter}) {
    if (statusFilter != null && status != statusFilter) {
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
