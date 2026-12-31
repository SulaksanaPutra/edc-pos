import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:pos/adapters/printer/simulated_esc_pos_printer_adapter.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/features/boot_shift/presentation/bloc/peripheral_health_bloc.dart';
import 'package:pos/ports/receipt_printer_port.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('PeripheralHealthBloc', () {
    test('streams EDC and printer health updates and runs quick check', () async {
      final registry = FaultInjectionRegistry();
      final edc = SimulatedHalEdcAdapter(currency: idr, faultRegistry: registry);
      final printer = SimulatedEscPosPrinterAdapter(faultRegistry: registry);
      final edcController = StreamController<EdcConnectionState>.broadcast();
      final printerController = StreamController<PrinterStatus>.broadcast();

      final bloc = PeripheralHealthBloc(
        edcDriver: edc,
        receiptPrinter: printer,
        edcStatusStream: edcController.stream,
        printerStatusStream: printerController.stream,
      );
      addTearDown(() async {
        await bloc.close();
        await edcController.close();
        await printerController.close();
        await registry.dispose();
      });

      bloc.add(const PeripheralHealthStarted());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.isEdcReady, isTrue);
      expect(bloc.state.isPrinterReady, isTrue);
      expect(bloc.state.allPeripheralsReady, isTrue);
      expect(bloc.state.lastQuickCheckPassed, isTrue);

      edcController.add(EdcConnectionState.reconnecting);
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.edcState, EdcConnectionState.reconnecting);

      for (final status in PrinterStatus.values) {
        printerController.add(status);
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.printerStatus, status);
        expect(bloc.state.hasPrinterFault, status != PrinterStatus.paperOk);
      }

      edc.setDisconnected(disconnected: true);
      printer.setStatus(PrinterStatus.paperOut);
      bloc.add(const PeripheralQuickCheckRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.edcState, EdcConnectionState.disconnected);
      expect(bloc.state.printerStatus, PrinterStatus.paperOut);
      expect(bloc.state.lastQuickCheckPassed, isFalse);
    });

    test('redacts Bluetooth MAC addresses and key material from messages', () {
      const raw = 'Paired EDC MAC 88:C6:22:A1:0F:9E alt AA-BB-CC-DD-EE-FF key=supersecretkey123';
      final sanitized = PeripheralHealthBloc.sanitizePeripheralMessage(raw);

      expect(sanitized, isNot(contains('88:C6:22:A1:0F:9E')));
      expect(sanitized, isNot(contains('AA-BB-CC-DD-EE-FF')));
      expect(sanitized, isNot(contains('supersecretkey123')));
      expect(sanitized, contains('[REDACTED_MAC]'));
      expect(sanitized, contains('[REDACTED_KEY]'));
    });
  });
}
