import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/edc_health_status.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter/foundation.dart';

/// Immutable snapshot of hardware peripheral readiness shown on `01B`.
@immutable
class PeripheralHealthSnapshot {
  const PeripheralHealthSnapshot({
    required this.edcStatus,
    required this.printerStatus,
    this.edcModelLabel = 'PAX A920',
    this.printerModelLabel = 'ESC/POS',
    this.isPinging = false,
  });

  /// Default nominal snapshot for connected peripherals.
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

  /// Sanitized EDC status label guaranteed free of raw MAC/key material.
  String get edcDisplayLabel {
    final safeModel = sanitizeDiagnosticLabel(edcModelLabel, fallback: 'EDC');
    if (isPinging) {
      return '$safeModel (Checking...)';
    }
    return switch (edcStatus) {
      EdcHealthStatus.connected => '$safeModel (Connected)',
      EdcHealthStatus.reconnecting => '$safeModel (Reconnecting)',
      EdcHealthStatus.disconnected => 'Disconnected',
      EdcHealthStatus.checking => '$safeModel (Checking...)',
    };
  }

  /// Sanitized receipt printer status label free of raw MAC/key material.
  String get printerDisplayLabel {
    final safeModel = sanitizeDiagnosticLabel(printerModelLabel, fallback: 'ESC/POS');
    if (isPinging) {
      return '$safeModel (Checking...)';
    }
    return switch (printerStatus) {
      PrinterStatus.paperOk => '$safeModel (Paper OK)',
      PrinterStatus.paperOut => 'Paper Out',
      PrinterStatus.lidOpen => 'Lid Open',
      PrinterStatus.lowBattery => 'Low Battery',
      PrinterStatus.bluetoothTimeout => 'Bluetooth Timeout',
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

/// Strips Bluetooth MAC addresses, SQLite file offsets, and cryptographic key
/// material from diagnostic display strings (`SEC-02`/`SEC-03`).
String sanitizeDiagnosticLabel(String raw, {String fallback = 'Unavailable'}) {
  final cleaned = raw
      .replaceAll(_macPattern, '')
      .replaceAll(_sqliteOffsetPattern, '')
      .replaceAll(_keyMaterialPattern, '')
      .replaceAll(_emptyParensPattern, '')
      .replaceAll(_multiSpacePattern, ' ')
      .trim();
  return cleaned.isEmpty ? fallback : cleaned;
}
