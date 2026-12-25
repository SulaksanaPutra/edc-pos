import 'package:aegistill_mpos/adapters/printer/simulated_esc_pos_printer_adapter.dart';
import 'package:aegistill_mpos/core/utils/fault_injection_registry.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SimulatedEscPosPrinterAdapter', () {
    test('discovers printers, captures sanitized ESC/POS buffers, and stamps reprints', () async {
      final registry = FaultInjectionRegistry();
      addTearDown(registry.dispose);
      final adapter = SimulatedEscPosPrinterAdapter(faultRegistry: registry);

      final devices = await adapter.discoverPrinters();
      expect(devices, hasLength(2));
      expect(await adapter.getStatus(), PrinterStatus.paperOk);

      final firstStatus = await adapter.printReceipt(
        const ReceiptPrintRequest(
          orderId: 'ord-1',
          receiptNumber: 'RCP-001',
          contentLines: <String>['CARD 4811111111111114', 'TOTAL Rp 75.000'],
          printCount: 1,
        ),
      );
      expect(firstStatus, PrinterStatus.paperOk);
      expect(adapter.capturedBuffers, hasLength(1));
      expect(adapter.capturedReceipts.single, isNot(contains('4811111111111114')));
      expect(adapter.capturedReceipts.single, isNot(contains('DUPLICATE REPRINT')));

      final reprintStatus = await adapter.printReceipt(
        const ReceiptPrintRequest(
          orderId: 'ord-1',
          receiptNumber: 'RCP-001',
          contentLines: <String>['TOTAL Rp 75.000'],
          printCount: 2,
        ),
      );
      expect(reprintStatus, PrinterStatus.paperOk);
      expect(adapter.capturedReceipts.last, contains('DUPLICATE REPRINT (COPY #2)'));

      await adapter.openCashDrawer();
      expect(adapter.cashDrawerOpenCount, 1);
      expect(adapter.drawerPulseHistory, hasLength(1));
    });

    test('injects jam printer fault and explicit hardware fault states', () async {
      final registry = FaultInjectionRegistry()..arm(ChaosFaultId.jamPrinterPostApproval);
      addTearDown(registry.dispose);
      final adapter = SimulatedEscPosPrinterAdapter(faultRegistry: registry);

      expect(await adapter.getStatus(), PrinterStatus.paperOut);
      final status = await adapter.printReceipt(
        const ReceiptPrintRequest(
          orderId: 'ord-2',
          receiptNumber: 'RCP-002',
          contentLines: <String>['TOTAL Rp 50.000'],
          printCount: 1,
        ),
      );
      expect(status, PrinterStatus.paperOut);
      expect(adapter.capturedBuffers, isEmpty);

      adapter.setStatus(PrinterStatus.lidOpen);
      expect(await adapter.getStatus(), PrinterStatus.lidOpen);
    });
  });
}
