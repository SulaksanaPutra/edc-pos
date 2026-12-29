import 'package:dio/dio.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/ports/receipt_printer_port.dart';

class RemoteHttpPrinterAdapter implements ReceiptPrinterPort {
  RemoteHttpPrinterAdapter({required Dio dio}) : _dio = dio;

  final Dio _dio;

  static const Map<String, PrinterStatus> _statusByCode = <String, PrinterStatus>{
    'PAPER_OK': PrinterStatus.paperOk,
    'OK': PrinterStatus.paperOk,
    'PAPER_OUT': PrinterStatus.paperOut,
    'LID_OPEN': PrinterStatus.lidOpen,
    'LOW_BATTERY': PrinterStatus.lowBattery,
    'BLUETOOTH_TIMEOUT': PrinterStatus.bluetoothTimeout,
  };

  @override
  Future<List<PrinterDevice>> discoverPrinters() async {
    try {
      final response = await _dio.get<Map<String, Object?>>('/__hal/printer/devices');
      final rawDevices = response.data?['devices'];
      if (rawDevices is! List<Object?>) {
        return const <PrinterDevice>[];
      }
      final result = <PrinterDevice>[];
      for (final entry in rawDevices) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final deviceId = entry['deviceId'];
        final name = entry['name'];
        if (deviceId is! String || name is! String) {
          continue;
        }
        result.add(
          PrinterDevice(
            deviceId: deviceId,
            name: PanMasker.sanitize(name),
            status: _decodeStatus(entry['status']),
            isActive: entry['isActive'] == true,
          ),
        );
      }
      return result;
    } on DioException {
      return const <PrinterDevice>[];
    }
  }

  @override
  Future<PrinterDevice?> getActivePrinter() async {
    final devices = await discoverPrinters();
    if (devices.isEmpty) {
      return null;
    }
    for (final device in devices) {
      if (device.isActive) {
        return device;
      }
    }
    return devices.first;
  }

  @override
  Future<void> setActivePrinter(String deviceId) async {
    await _dio.post<Object?>(
      '/__hal/printer/active',
      data: <String, Object?>{'deviceId': deviceId},
    );
  }

  @override
  Future<PrinterStatus> getStatus() async {
    try {
      final response = await _dio.get<Map<String, Object?>>('/__hal/printer/status');
      return _decodeStatus(response.data?['status']);
    } on DioException {
      return PrinterStatus.bluetoothTimeout;
    }
  }

  @override
  Future<PrinterStatus> printReceipt(ReceiptPrintRequest request) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/__hal/printer/print',
        data: <String, Object?>{
          'orderId': request.orderId,
          'receiptNumber': request.receiptNumber,
          'printCount': request.printCount,
          'contentLines': request.contentLines,
        },
      );
      return _decodeStatus(response.data?['status']);
    } on DioException {
      return PrinterStatus.bluetoothTimeout;
    }
  }

  @override
  Future<void> openCashDrawer() async {
    await _dio.post<Object?>('/__hal/printer/cash-drawer');
  }

  PrinterStatus _decodeStatus(Object? raw) {
    if (raw is String) {
      return _statusByCode[raw.trim().toUpperCase()] ?? PrinterStatus.bluetoothTimeout;
    }
    return PrinterStatus.bluetoothTimeout;
  }
}
