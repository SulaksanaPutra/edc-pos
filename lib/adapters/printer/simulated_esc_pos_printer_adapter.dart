import 'dart:convert';

import 'package:aegistill_mpos/core/utils/fault_injection_registry.dart';
import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';

/// Simulated ESC/POS thermal printer adapter implementing [ReceiptPrinterPort].
///
/// Supports multi-printer discovery, raw ESC/POS buffer capture (including
/// duplicate reprint headers), all [PrinterStatus] fault states, and mandatory
/// [PanMasker.sanitize] filtering for 100% of receipt text and telemetry.
class SimulatedEscPosPrinterAdapter implements ReceiptPrinterPort {
  SimulatedEscPosPrinterAdapter({FaultInjectionRegistry? faultRegistry, this.telemetrySink})
    : _faultRegistry = faultRegistry ?? FaultInjectionRegistry();

  static const List<int> _escInit = <int>[0x1B, 0x40];
  static const List<int> _escCut = <int>[0x1D, 0x56, 0x42, 0x00];
  static const List<int> _escDrawerPulse = <int>[0x1B, 0x70, 0x00, 0x19, 0xFA];

  final FaultInjectionRegistry _faultRegistry;
  final void Function(String sanitizedLine)? telemetrySink;

  final List<List<int>> _capturedBuffers = <List<int>>[];
  final List<String> _capturedReceipts = <String>[];
  final List<List<int>> _drawerPulseHistory = <List<int>>[];
  final List<String> _telemetryLog = <String>[];

  static const String _defaultPrinterId = 'sim-internal-thermal-01';

  PrinterStatus _status = PrinterStatus.paperOk;
  String _activePrinterId = _defaultPrinterId;
  int _cashDrawerOpenCount = 0;

  /// Raw captured ESC/POS byte buffers for deterministic assertions.
  List<List<int>> get capturedBuffers => List<List<int>>.unmodifiable(_capturedBuffers);

  /// Captured UTF-8 sanitized receipt text corresponding to [capturedBuffers].
  List<String> get capturedReceipts => List<String>.unmodifiable(_capturedReceipts);

  /// Raw ESC/POS cash drawer kick pulses emitted via [openCashDrawer].
  List<List<int>> get drawerPulseHistory => List<List<int>>.unmodifiable(_drawerPulseHistory);

  /// Unmodifiable view of sanitized telemetry emitted by this adapter.
  List<String> get telemetryLog => List<String>.unmodifiable(_telemetryLog);

  /// Number of times [openCashDrawer] was called.
  int get cashDrawerOpenCount => _cashDrawerOpenCount;

  /// Injects one of the supported [PrinterStatus] hardware states.
  void setStatus(PrinterStatus status) {
    _status = status;
    _log('Printer status set to ${_statusLabel(status)}');
  }

  /// Clears captured buffers, receipt text, drawer pulses, and telemetry.
  void clearHistory() {
    _capturedBuffers.clear();
    _capturedReceipts.clear();
    _drawerPulseHistory.clear();
    _telemetryLog.clear();
    _cashDrawerOpenCount = 0;
  }

  /// Resets injected status and clears all captured history.
  void reset() {
    _status = PrinterStatus.paperOk;
    _activePrinterId = _defaultPrinterId;
    clearHistory();
  }

  /// Records a raw diagnostic message after mandatory [PanMasker.sanitize].
  String recordTelemetry(String rawMessage) => _log(rawMessage);

  @override
  Future<List<PrinterDevice>> discoverPrinters() async {
    final effectiveStatus = _resolveEffectiveStatus();
    _log('Discovered 2 simulated printers status=${_statusLabel(effectiveStatus)}');
    return <PrinterDevice>[
      PrinterDevice(
        deviceId: _defaultPrinterId,
        name: 'AegisTill Internal Thermal 58mm',
        status: effectiveStatus,
        isActive: _activePrinterId == _defaultPrinterId,
      ),
      PrinterDevice(
        deviceId: 'sim-bt-printer-02',
        name: 'AegisTill Bluetooth Portable 80mm',
        status: effectiveStatus,
        isActive: _activePrinterId == 'sim-bt-printer-02',
      ),
    ];
  }

  @override
  Future<PrinterDevice?> getActivePrinter() async {
    final devices = await discoverPrinters();
    for (final device in devices) {
      if (device.isActive) {
        return device;
      }
    }
    return devices.isEmpty ? null : devices.first;
  }

  @override
  Future<void> setActivePrinter(String deviceId) async {
    _activePrinterId = deviceId;
    _log('Active printer set to $deviceId');
  }

  @override
  Future<PrinterStatus> getStatus() async {
    final effectiveStatus = _resolveEffectiveStatus();
    _log('Printer status queried=${_statusLabel(effectiveStatus)}');
    return effectiveStatus;
  }

  @override
  Future<PrinterStatus> printReceipt(ReceiptPrintRequest request) async {
    final effectiveStatus = _resolveEffectiveStatus();
    if (effectiveStatus != PrinterStatus.paperOk) {
      _log(
        'Print aborted order=${request.orderId} '
        'receipt=${request.receiptNumber} '
        'status=${_statusLabel(effectiveStatus)}',
      );
      return effectiveStatus;
    }

    final lines = <String>[
      if (request.printCount > 1) '*** DUPLICATE REPRINT (COPY #${request.printCount}) ***',
      'ORDER: ${PanMasker.sanitize(request.orderId)}',
      'RECEIPT: ${PanMasker.sanitize(request.receiptNumber)}',
      ...request.contentLines.map(PanMasker.sanitize),
    ];

    final renderedText = '${lines.join('\n')}\n';
    final textBytes = utf8.encode(renderedText);
    final buffer = List<int>.unmodifiable(<int>[..._escInit, ...textBytes, ..._escCut]);

    _capturedBuffers.add(buffer);
    _capturedReceipts.add(renderedText);
    _log(
      'Printed receipt=${PanMasker.sanitize(request.receiptNumber)} '
      'order=${PanMasker.sanitize(request.orderId)} '
      'printCount=${request.printCount} bytes=${buffer.length}',
    );
    return PrinterStatus.paperOk;
  }

  @override
  Future<void> openCashDrawer() async {
    _cashDrawerOpenCount += 1;
    _drawerPulseHistory.add(List<int>.unmodifiable(_escDrawerPulse));
    _log('Cash drawer pulse sent count=$_cashDrawerOpenCount');
  }

  PrinterStatus _resolveEffectiveStatus() {
    if (_status != PrinterStatus.paperOk) {
      return _status;
    }
    if (_faultRegistry.hasJamPrinterPostApproval) {
      return PrinterStatus.paperOut;
    }
    return PrinterStatus.paperOk;
  }

  String _statusLabel(PrinterStatus status) => switch (status) {
    PrinterStatus.paperOk => 'PAPER_OK',
    PrinterStatus.paperOut => 'PAPER_OUT',
    PrinterStatus.lidOpen => 'LID_OPEN',
    PrinterStatus.lowBattery => 'LOW_BATTERY',
    PrinterStatus.bluetoothTimeout => 'BLUETOOTH_TIMEOUT',
  };

  String _log(String raw) {
    final sanitized = PanMasker.sanitize(raw);
    _telemetryLog.add(sanitized);
    telemetrySink?.call(sanitized);
    return sanitized;
  }
}
