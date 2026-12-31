import 'package:pos/core/copy/strings/supervisor_strings.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';

extension TransactionStatusLabels on SupervisorStrings {
  String transactionStatus(TransactionStatus? status) => switch (status) {
    null => statusAll,
    TransactionStatus.unsettled => statusUnsettled,
    TransactionStatus.settled => statusSettled,
    TransactionStatus.partiallyRefunded => statusPartiallyRefunded,
    TransactionStatus.voided => statusVoided,
  };
}
