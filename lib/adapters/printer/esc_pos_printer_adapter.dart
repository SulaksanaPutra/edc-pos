import 'dart:convert';
import 'dart:typed_data';

import 'package:aegistill_mpos/adapters/edc/hal_exceptions.dart';
import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter/services.dart';

class EscPosPrinterAdapter implements ReceiptPrinterPort {
  EscPosPrinterAdapter({MethodChannel methodChannel = defaultMethodChannel})
    : _methodChannel = methodChannel;

  static const MethodChannel defaultMethodChannel = MethodChannel(
    'com.aegistill.pos/esc_pos_printer',
  );

  static const String duplicateHeader = '*** DUPLICATE COPY / REPRINT ***';

  static const List<int> cmdInitialize = <int>[0x1B, 0x40];
  static const List<int> cmdAlignLeft = <int>[0x1B, 0x61, 0x00];
  static const List<int> cmdAlignCenter = <int>[0x1B, 0x61, 0x01];
  static const List<int> cmdBoldOn = <int>[0x1B, 0x45, 0x01];
  static const List<int> cmdBoldOff = <int>[0x1B, 0x45, 0x00];
  static const List<int> cmdLineFeed = <int>[0x0A];
  static const List<int> cmdPartialCut = <int>[0x1D, 0x56, 0x42, 0x00];
  static const List<int> cmdCashDrawerKick = <int>[0x1B, 0x70, 0x00, 0x19, 0xFA];

  static const Map<String, PrinterStatus> _statusByCode = <String, PrinterStatus>{
    'PAPER_OK': PrinterStatus.paperOk,
    'OK': PrinterStatus.paperOk,
    'PAPER_OUT': PrinterStatus.paperOut,
    'LID_OPEN': PrinterStatus.lidOpen,
    'LOW_BATTERY': PrinterStatus.lowBattery,
    'BLUETOOTH_TIMEOUT': PrinterStatus.bluetoothTimeout,
  };

  final MethodChannel _methodChannel;
  String? _activePrinterId;

  @override
  Future<List<PrinterDevice>> discoverPrinters() async {
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('discoverPrinters');
      if (raw is! List<Object?>) {
        return const <PrinterDevice>[];
      }
      final devices = <PrinterDevice>[];
      for (final entry in raw) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final deviceId = entry['deviceId'];
        final name = entry['name'];
        if (deviceId is! String || name is! String) {
          continue;
        }
        final entryActive = entry['isActive'] == true;
        devices.add(
          PrinterDevice(
            deviceId: deviceId,
            name: PanMasker.sanitize(name),
            status: decodeStatus(entry['status']),
            isActive: _activePrinterId != null ? deviceId == _activePrinterId : entryActive,
          ),
        );
      }
      return devices;
    } on Object catch (error) {
      throw _mapError(error);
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
    try {
      await _methodChannel.invokeMethod<void>('setActivePrinter', <String, Object?>{
        'deviceId': deviceId,
      });
      _activePrinterId = deviceId;
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<PrinterStatus> getStatus() async {
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('getStatus');
      return decodeStatus(raw);
    } on MissingPluginException {
      return PrinterStatus.bluetoothTimeout;
    } on PlatformException {
      return PrinterStatus.bluetoothTimeout;
    }
  }

  @override
  Future<PrinterStatus> printReceipt(ReceiptPrintRequest request) async {
    final frame = buildReceiptBytes(request);
    try {
      final raw = await _methodChannel.invokeMethod<Object?>('printReceipt', <String, Object?>{
        'orderId': request.orderId,
        'receiptNumber': request.receiptNumber,
        'printCount': request.printCount,
        'isDuplicate': request.printCount >= 1,
        'bytes': frame,
      });
      return decodeStatus(raw);
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<void> openCashDrawer() async {
    try {
      await _methodChannel.invokeMethod<void>('sendRawBytes', <String, Object?>{
        'bytes': Uint8List.fromList(cmdCashDrawerKick),
      });
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  Uint8List buildReceiptBytes(ReceiptPrintRequest request) {
    final builder = BytesBuilder(copy: false)..add(cmdInitialize);

    if (request.printCount >= 1) {
      builder
        ..add(cmdAlignCenter)
        ..add(cmdBoldOn)
        ..add(utf8.encode(duplicateHeader))
        ..add(cmdLineFeed)
        ..add(cmdBoldOff)
        ..add(cmdAlignLeft);
    }

    for (final line in request.contentLines) {
      final safeLine = PanMasker.sanitize(line);
      builder
        ..add(utf8.encode(safeLine))
        ..add(cmdLineFeed);
    }

    builder
      ..add(cmdLineFeed)
      ..add(cmdPartialCut);

    return builder.takeBytes();
  }

  static PrinterStatus decodeStatus(Object? raw) {
    if (raw is String) {
      return _statusByCode[raw.toUpperCase()] ?? PrinterStatus.bluetoothTimeout;
    }
    if (raw is Map<Object?, Object?>) {
      final code = raw['status'];
      if (code is String) {
        return _statusByCode[code.toUpperCase()] ?? PrinterStatus.bluetoothTimeout;
      }
    }
    return PrinterStatus.bluetoothTimeout;
  }

  HalException _mapError(Object error) {
    if (error is HalException) {
      return error;
    }
    if (error is MissingPluginException) {
      return HalException(
        code: HalErrorCode.channelUnavailable,
        message: error.message ?? 'Printer platform channel unavailable',
      );
    }
    if (error is PlatformException) {
      return HalException(
        code: HalException.mapPlatformCode(error.code),
        platformCode: error.code,
        message: error.message ?? 'Printer platform communication failure',
      );
    }
    return HalException(code: HalErrorCode.unknown, message: error.toString());
  }
}
