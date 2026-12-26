import 'dart:convert';

import 'package:aegistill_mpos/adapters/edc/hal_exceptions.dart';
import 'package:aegistill_mpos/adapters/edc/platform_channel_edc_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/platform_connectivity_adapter.dart';
import 'package:aegistill_mpos/adapters/printer/esc_pos_printer_adapter.dart';
import 'package:aegistill_mpos/adapters/security/platform_attestation_adapter.dart';
import 'package:aegistill_mpos/ports/connectivity_port.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('PlatformChannelEdcAdapter', () {
    const methodChannel = MethodChannel('com.aegistill.pos/edc_hardware');
    const telemetryChannel = EventChannel('com.aegistill.pos/edc_telemetry');

    tearDown(() {
      messenger
        ..setMockMethodCallHandler(methodChannel, null)
        ..setMockMessageHandler(telemetryChannel.name, null);
    });

    test('decodes approved frame, masks PAN, and queries batch totals', () async {
      messenger
        ..setMockMethodCallHandler(methodChannel, (MethodCall call) async {
          if (call.method == 'startEmvPayment') {
            return <String, Object?>{
              'phase': 'APPROVED',
              'message': 'Card 4811111111111114 approved',
              'stan': '000042',
              'approvalCode': 'AUTH42',
              'maskedPan': '4811111111111114',
              'cardTokenHash': 'tok_42',
            };
          }
          if (call.method == 'queryBatchTotals') {
            return <String, Object?>{
              'batchId': 'BATCH-PROD-01',
              'transactionCount': 3,
              'totalMinor': 250000,
            };
          }
          if (call.method == 'checkConnection') {
            return true;
          }
          return null;
        })
        ..setMockMessageHandler(telemetryChannel.name, (ByteData? message) async {
          return const StandardMethodCodec().encodeSuccessEnvelope(null);
        });

      final adapter = PlatformChannelEdcAdapter();
      final frames = await adapter
          .startSale(idempotencyKey: 'idem-1', amountMinor: 100000)
          .toList();

      expect(frames, hasLength(1));
      expect(frames.single.phase, EdcTerminalPhase.approved);
      expect(frames.single.maskedPan, '481111******1114');
      expect(frames.single.sanitizedMessage, isNot(contains('4811111111111114')));

      final totals = await adapter.queryBatchTotals();
      expect(totals.batchId, 'BATCH-PROD-01');
      expect(totals.transactionCount, 3);
      expect(totals.totalMinor, 250000);
      expect(await adapter.checkConnection(), isTrue);
    });

    test('maps PlatformException to sanitized HalException', () async {
      messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
        throw PlatformException(code: 'TIMEOUT', message: 'EDC timeout on 4811111111111114');
      });

      final adapter = PlatformChannelEdcAdapter();
      await expectLater(
        adapter.cancelActiveSale(),
        throwsA(
          isA<HalException>()
              .having((e) => e.code, 'code', HalErrorCode.timeout)
              .having((e) => e.message, 'message', isNot(contains('4811111111111114'))),
        ),
      );
    });
  });

  group('EscPosPrinterAdapter', () {
    const channel = MethodChannel('com.aegistill.pos/esc_pos_printer');

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('builds ESC/POS bytes with duplicate header and sanitizes PANs', () async {
      Map<Object?, Object?>? lastArgs;
      messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
        if (call.method == 'discoverPrinters') {
          return <Object?>[
            <String, Object?>{'deviceId': 'bt-01', 'name': 'Thermal 58mm', 'status': 'PAPER_OK'},
          ];
        }
        if (call.method == 'printReceipt') {
          lastArgs = call.arguments as Map<Object?, Object?>?;
          return 'PAPER_OK';
        }
        if (call.method == 'getStatus') {
          return <String, Object?>{'status': 'PAPER_OUT'};
        }
        return null;
      });

      final adapter = EscPosPrinterAdapter();
      final devices = await adapter.discoverPrinters();
      expect(devices, hasLength(1));
      expect(devices.single.status, PrinterStatus.paperOk);

      final status = await adapter.printReceipt(
        const ReceiptPrintRequest(
          orderId: 'ord-1',
          receiptNumber: 'RCP-1',
          contentLines: <String>['CARD 4811111111111114', 'TOTAL Rp 50.000'],
          printCount: 1,
        ),
      );
      expect(status, PrinterStatus.paperOk);
      final bytes = lastArgs?['bytes'] as Uint8List?;
      expect(bytes, isNotNull);
      final decoded = utf8.decode(bytes ?? Uint8List(0), allowMalformed: true);
      expect(decoded, contains(EscPosPrinterAdapter.duplicateHeader));
      expect(decoded, isNot(contains('4811111111111114')));

      expect(await adapter.getStatus(), PrinterStatus.paperOut);
      await adapter.openCashDrawer();
    });
  });

  group('PlatformAttestationAdapter', () {
    const channel = MethodChannel('com.aegistill.pos/attestation');

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
    });

    test('parses trusted attestation and fails closed when channel missing', () async {
      messenger.setMockMethodCallHandler(channel, (MethodCall call) async {
        if (call.method == 'verifyIntegrity') {
          return <String, Object?>{
            'isDeviceTrusted': true,
            'isSimBound': true,
            'serverEpochMs': 1735000000000,
            'deviceClockDriftMs': 120,
          };
        }
        if (call.method == 'verifySupervisorOverrideQr') {
          return true;
        }
        return null;
      });

      final adapter = PlatformAttestationAdapter();
      final result = await adapter.verifyIntegrity();
      expect(result.isDeviceTrusted, isTrue);
      expect(result.isSimBound, isTrue);
      expect(result.serverEpochMs, 1735000000000);
      expect(await adapter.verifySupervisorOverrideQr('signed-jwt'), isTrue);
      expect(await adapter.verifySupervisorOverrideQr('   '), isFalse);

      messenger.setMockMethodCallHandler(channel, null);
      final failed = await adapter.verifyIntegrity();
      expect(failed.isDeviceTrusted, isFalse);
      expect(failed.isSimBound, isFalse);
    });
  });

  group('PlatformConnectivityAdapter', () {
    const methodChannel = MethodChannel('com.aegistill.pos/connectivity');

    tearDown(() {
      messenger.setMockMethodCallHandler(methodChannel, null);
    });

    test('decodes online/offline states and fails safe to offline', () async {
      messenger.setMockMethodCallHandler(methodChannel, (MethodCall call) async {
        return 'ONLINE';
      });

      final adapter = PlatformConnectivityAdapter();
      expect(await adapter.currentStatus(), ConnectivityState.online);
      expect(
        PlatformConnectivityAdapter.decodeStatus(<String, Object?>{'isOnline': false}),
        ConnectivityState.offline,
      );

      messenger.setMockMethodCallHandler(methodChannel, null);
      expect(await adapter.currentStatus(), ConnectivityState.offline);
    });
  });
}
