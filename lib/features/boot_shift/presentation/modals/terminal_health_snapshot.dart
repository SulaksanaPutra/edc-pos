import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter/foundation.dart';

/// Maximum acceptable absolute server clock drift in milliseconds (2.0s).
const int kMaxClockDriftMs = 2000;

/// Outcome state for each core pre-flight integrity check shown on `01B`.
enum IntegrityCheckStatus { verified, warning, failed, checking }

/// Connection readiness state for the EDC terminal shown on `01B`.
enum EdcHealthStatus { connected, reconnecting, disconnected, checking }

/// Immutable snapshot of the 4 core integrity checks and attestation TTL.
@immutable
class TerminalIntegritySnapshot {
  const TerminalIntegritySnapshot({
    required this.deviceIntegrity,
    required this.hardwareSimBinding,
    required this.serverClockDriftMs,
    required this.walUnresolvedCount,
    required this.attestationTtlHours,
    this.isChecking = false,
  });

  /// Default nominal snapshot for initial hydration states.
  const TerminalIntegritySnapshot.nominal({
    this.serverClockDriftMs = 200,
    this.walUnresolvedCount = 0,
    this.attestationTtlHours = 23,
  }) : deviceIntegrity = IntegrityCheckStatus.verified,
       hardwareSimBinding = IntegrityCheckStatus.verified,
       isChecking = false;

  final IntegrityCheckStatus deviceIntegrity;
  final IntegrityCheckStatus hardwareSimBinding;
  final int serverClockDriftMs;
  final int walUnresolvedCount;
  final int attestationTtlHours;
  final bool isChecking;

  /// Status derived from `serverClockDriftMs <= 2000ms`.
  IntegrityCheckStatus get clockSyncStatus {
    if (isChecking) {
      return IntegrityCheckStatus.checking;
    }
    return serverClockDriftMs.abs() <= kMaxClockDriftMs
        ? IntegrityCheckStatus.verified
        : IntegrityCheckStatus.warning;
  }

  /// Status derived from `walUnresolvedCount == 0`.
  IntegrityCheckStatus get walStatus {
    if (isChecking) {
      return IntegrityCheckStatus.checking;
    }
    return walUnresolvedCount == 0 ? IntegrityCheckStatus.verified : IntegrityCheckStatus.warning;
  }

  /// Integer-only formatted clock drift string (e.g. `Synced · ±0.2s`).
  String get clockSyncLabel {
    if (isChecking) {
      return 'Checking...';
    }
    final absMs = serverClockDriftMs.abs();
    if (absMs > kMaxClockDriftMs) {
      return 'Skew Exceeds 2.0s';
    }
    final seconds = absMs ~/ 1000;
    final tenths = (absMs % 1000) ~/ 100;
    return 'Synced · ±$seconds.${tenths}s';
  }

  /// Human-readable WAL journal status label without file offsets.
  String get walLabel {
    if (isChecking) {
      return 'Checking...';
    }
    if (walUnresolvedCount <= 0) {
      return 'Clean · 0 pending';
    }
    return '$walUnresolvedCount unresolved';
  }

  /// Centered attestation TTL footer caption.
  String get attestationTtlLabel {
    if (attestationTtlHours <= 0) {
      return 'Attestation token expired';
    }
    final unit = attestationTtlHours == 1 ? 'hour' : 'hours';
    return 'Attestation token valid for $attestationTtlHours $unit';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TerminalIntegritySnapshot &&
            other.deviceIntegrity == deviceIntegrity &&
            other.hardwareSimBinding == hardwareSimBinding &&
            other.serverClockDriftMs == serverClockDriftMs &&
            other.walUnresolvedCount == walUnresolvedCount &&
            other.attestationTtlHours == attestationTtlHours &&
            other.isChecking == isChecking;
  }

  @override
  int get hashCode => Object.hash(
    deviceIntegrity,
    hardwareSimBinding,
    serverClockDriftMs,
    walUnresolvedCount,
    attestationTtlHours,
    isChecking,
  );
}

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
