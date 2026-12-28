import 'package:aegistill_mpos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/self_checkout_session.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockWalRepository extends Mock implements WalRepositoryPort {}

void main() {
  const sampleItem = CatalogItem(
    id: 'cat-1',
    sku: 'BEV-ESP',
    name: 'Double Espresso',
    category: CatalogCategory.bev,
    unitPriceMinor: 32000,
    stockCount: 50,
  );

  group('SelfCheckoutBffAdapter (local sandbox pipeline)', () {
    late _MockWalRepository wal;
    late FakeDualClock clock;
    late SelfCheckoutBffAdapter adapter;

    setUp(() {
      wal = _MockWalRepository();
      clock = FakeDualClock(initialMonotonicMs: 5000);
      when(wal.getActiveCatalogItems).thenAnswer((_) async => const <CatalogItem>[sampleItem]);
      adapter = SelfCheckoutBffAdapter(walRepository: wal, clock: clock);
    });

    test('starts session, scans valid item, and returns structured error on unknown SKU', () async {
      final start = await adapter.startSession(terminalId: 'KIOSK-01');
      expect(start.isOk, isTrue);
      final session = start.data!;
      expect(session.status, SelfCheckoutSessionStatus.active);
      expect(session.expiresAtMonotonicMs, greaterThan(clock.monotonicMs));

      final hit = await adapter.scanItem(sessionId: session.sessionId, barcode: 'BEV-ESP');
      expect(hit.isOk, isTrue);
      expect(hit.data?.name, 'Double Espresso');

      final miss = await adapter.scanItem(sessionId: session.sessionId, barcode: 'UNKNOWN-99');
      expect(miss.isOk, isFalse);
      expect(miss.error?.errorCode, 'ITEM_NOT_FOUND');
      expect(miss.error?.retryable, isTrue);
      expect(miss.error?.serverEpochMs, 1735000000000);

      final blank = await adapter.scanItem(sessionId: session.sessionId, barcode: '   ');
      expect(blank.isOk, isFalse);
      expect(blank.error?.errorCode, 'INVALID_BARCODE');
    });

    test('requests and resolves attendant assistance and completes session once', () async {
      final session = (await adapter.startSession(terminalId: 'KIOSK-01')).data!;

      final helped = await adapter.requestAssistance(
        sessionId: session.sessionId,
        reason: "Item Won't Scan",
      );
      expect(helped.isOk, isTrue);
      expect(helped.data?.status, SelfCheckoutSessionStatus.assistancePending);
      expect(helped.data?.assistanceRequested, isTrue);

      final resolved = await adapter.resolveAssistance(
        sessionId: session.sessionId,
        supervisorId: 'op-sup-01',
      );
      expect(resolved.isOk, isTrue);
      expect(resolved.data?.status, SelfCheckoutSessionStatus.active);
      expect(resolved.data?.assistanceRequested, isFalse);
      expect(resolved.data?.resolvedBySupervisorId, 'op-sup-01');

      final completed = await adapter.completeSession(
        sessionId: session.sessionId,
        orderId: '20261201001',
      );
      expect(completed.isOk, isTrue);
      expect(completed.data?.status, SelfCheckoutSessionStatus.completed);

      final duplicateComplete = await adapter.completeSession(sessionId: session.sessionId);
      expect(duplicateComplete.isOk, isFalse);
      expect(duplicateComplete.error?.errorCode, 'SESSION_NOT_ACTIVE');
    });
  });
}
