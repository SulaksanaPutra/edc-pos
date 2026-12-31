import 'package:flutter/foundation.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/core/copy/strings/receipt_strings.dart';
import 'package:pos/features/boot_shift/presentation/widgets/edc_health_status.dart';
import 'package:pos/ports/receipt_printer_port.dart';

@immutable
class PeripheralHealthSnapshot {
  const PeripheralHealthSnapshot({
    required this.edcStatus,
    required this.printerStatus,
    this.edcModelLabel = 'PAX A920',
    this.printerModelLabel = 'ESC/POS',
    this.isPinging = false,
  });

  const PeripheralHealthSnapshot.nominal({
    this.edcModelLabel = 'PAX A920',
    this.printerModelLabel = 'ESC/POS',
  }) : edcStatus = EdcHealthStatus.connected,
       printerStatus = PrinterStatus.paperOk,
       isPinging = false;

  final EdcHealthStatus edcStatus;
  final PrinterStatus printerStatus;
  final String edcModelLabel;
  final String printerModelLabel;
  final bool isPinging;

  String edcDisplayLabel(BootShiftStrings strings) {
    final safeModel = sanitizeDiagnosticLabel(edcModelLabel, fallback: 'EDC');
    if (isPinging) {
      return strings.modelChecking(safeModel);
    }
    return switch (edcStatus) {
      EdcHealthStatus.connected => strings.modelConnected(safeModel),
      EdcHealthStatus.reconnecting => strings.modelReconnecting(safeModel),
      EdcHealthStatus.disconnected => strings.disconnected,
      EdcHealthStatus.checking => strings.modelChecking(safeModel),
    };
  }

  String printerDisplayLabel(BootShiftStrings strings, ReceiptStrings receiptStrings) {
    final safeModel = sanitizeDiagnosticLabel(printerModelLabel, fallback: 'ESC/POS');
    if (isPinging) {
      return strings.modelChecking(safeModel);
    }
    return switch (printerStatus) {
      PrinterStatus.paperOk => strings.modelPaperOk(safeModel),
      PrinterStatus.paperOut => receiptStrings.paperOut,
      PrinterStatus.lidOpen => receiptStrings.lidOpen,
      PrinterStatus.lowBattery => receiptStrings.lowBattery,
      PrinterStatus.bluetoothTimeout => receiptStrings.bluetoothTimeout,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PeripheralHealthSnapshot &&
            other.edcStatus == edcStatus &&
            other.printerStatus == printerStatus &&
            other.edcModelLabel == edcModelLabel &&
            other.printerModelLabel == printerModelLabel &&
            other.isPinging == isPinging;
  }

  @override
  int get hashCode =>
      Object.hash(edcStatus, printerStatus, edcModelLabel, printerModelLabel, isPinging);
}

final RegExp _macPattern = RegExp(
  r'(?:\b(?:Bluetooth\s+)?MAC\s*[:=]?\s*)?(?:[0-9A-Fa-f]{2}[:\-]){3,5}[0-9A-Fa-f]{2}\b',
  caseSensitive: false,
);
final RegExp _sqliteOffsetPattern = RegExp(
  r'(?:offset\s*[:=]\s*0x[0-9A-Fa-f]+|\S+\.(?:db|sqlite|wal)\b)',
  caseSensitive: false,
);
final RegExp _keyMaterialPattern = RegExp(
  r'(?:-----BEGIN[^\r\n]*-----|(?:key|secret|token)\s*[:=]\s*\S+|\b[0-9A-Fa-f]{32,}\b)',
  caseSensitive: false,
);
final RegExp _emptyParensPattern = RegExp(r'\(\s*[,:\-\s]*\)');
final RegExp _multiSpacePattern = RegExp(r'\s+');

String sanitizeDiagnosticLabel(String raw, {required String fallback}) {
  final cleaned = raw
      .replaceAll(_macPattern, '')
      .replaceAll(_sqliteOffsetPattern, '')
      .replaceAll(_keyMaterialPattern, '')
      .replaceAll(_emptyParensPattern, '')
      .replaceAll(_multiSpacePattern, ' ')
      .trim();
  return cleaned.isEmpty ? fallback : cleaned;
}
