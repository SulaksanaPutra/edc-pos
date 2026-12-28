class ReceiptPrintFormatter {
  const ReceiptPrintFormatter._();

  static const String duplicateHeader = '*** DUPLICATE COPY / REPRINT ***';

  static List<String> formatReceiptLines({
    required String orderId,
    required int amountMinor,
    required String railLabel,
    required int printCountBeforeIncrement,
  }) {
    final lines = <String>[];
    if (printCountBeforeIncrement >= 1) {
      lines.add(duplicateHeader);
    }
    lines
      ..add('AEGISTILL MPOS RECEIPT')
      ..add('ORDER: $orderId')
      ..add('RAIL: $railLabel')
      ..add('TOTAL IDR: $amountMinor')
      ..add('STATUS: PAID');
    return lines;
  }
}
