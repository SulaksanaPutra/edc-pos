import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';

final class ShiftSales {
  const ShiftSales({required this.totalMinor, required this.history});

  final int totalMinor;
  final List<TransactionHistoryEntry> history;
}
