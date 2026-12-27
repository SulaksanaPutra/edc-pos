import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/daos/held_order_dao.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/core/constants/pos_invariants.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CartBloc pricing & Held Order persistence', () {
    const shiftId = 'shift-pos-01';
    const operatorId = 'op-cashier-01';
    const oatLatte = CatalogItem(
      id: 'cat-bev-02',
      sku: 'BEV-LAT',
      name: 'Kala Oat Latte',
      category: CatalogCategory.bev,
      unitPriceMinor: 48000,
      stockCount: 85,
    );
    const croissant = CatalogItem(
      id: 'cat-pst-01',
      sku: 'PST-CRS',
      name: 'Butter Croissant',
      category: CatalogCategory.pst,
      unitPriceMinor: 38000,
      stockCount: 24,
    );

    Future<({AegisDatabase db, HeldOrderDao heldDao, FakeDualClock clock, CartBloc bloc})>
    setUpEnv() async {
      final db = AegisDatabase(NativeDatabase.memory());
      final repo = WalRepositoryImpl(db);
      await repo.dao.insertTerminalConfigIfAbsent(
        const TerminalConfig(
          terminalId: 'POS-TEST-01',
          storeName: 'Test Store',
          branchCode: 'TEST-01',
          registerLabel: 'Register 01',
          defaultFloatMinor: 1500000,
          inventoryTrackingEnabled: true,
        ),
      );
      await repo.dao.insertOperatorIfAbsent(
        const Operator(
          id: operatorId,
          displayName: 'Test Cashier',
          shortName: 'Cashier',
          role: OperatorRole.cashier,
          pinHash: 'sha256:cashier_test',
        ),
      );
      await repo.dao.insertOperatorIfAbsent(
        const Operator(
          id: 'op-supervisor-01',
          displayName: 'Test Supervisor',
          shortName: 'Supervisor',
          role: OperatorRole.supervisor,
          pinHash: 'sha256:supervisor_test',
        ),
      );
      await repo.dao.insertCatalogItemIfAbsent(oatLatte);
      await repo.dao.insertCatalogItemIfAbsent(croissant);
      await repo.saveShiftSession(
        const ShiftSession(
          id: shiftId,
          terminalId: 'POS-TEST-01',
          batchNumber: 402,
          batchStatus: BatchStatus.open,
          ownerOperatorId: operatorId,
          activeOperatorId: operatorId,
          openingFloatMinor: 1500000,
          status: ShiftStatus.open,
          openedAtServerMs: 1735000000000,
          openedAtMonotonicMs: 0,
        ),
      );
      final heldDao = HeldOrderDao(db);
      final clock = FakeDualClock();
      final bloc = CartBloc(
        heldOrderDao: heldDao,
        clock: clock,
        shiftId: shiftId,
        operatorId: operatorId,
      )..add(const CartStarted());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return (db: db, heldDao: heldDao, clock: clock, bloc: bloc);
    }

    test('verifies Banker rounding midpoints, Member 10% toggle, and MDR isolation', () async {
      final env = await setUpEnv();
      addTearDown(() async {
        await env.bloc.close();
        await env.heldDao.close();
        await env.db.close();
      });

      env.bloc
        ..add(const CartCustomItemAdded(unitPriceMinor: 50, name: 'Mid50'))
        ..add(const CartMdrBasisPointsChanged(PosInvariants.edcCardMdrBasisPoints));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.taxMinor, 6);
      expect(env.bloc.state.cashRoundingMinor, 0);
      expect(env.bloc.state.totalMinor, 56);

      env.bloc
        ..add(const CartCleared())
        ..add(const CartCustomItemAdded(unitPriceMinor: 150, name: 'Mid150'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.taxMinor, 16);
      expect(env.bloc.state.totalMinor, 166);

      env.bloc
        ..add(const CartCleared())
        ..add(const CartCustomItemAdded(unitPriceMinor: 250, name: 'Mid250'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.taxMinor, 28);
      expect(env.bloc.state.totalMinor, 278);

      env.bloc
        ..add(const CartCleared())
        ..add(const CartItemAdded(oatLatte))
        ..add(const CartMdrBasisPointsChanged(PosInvariants.edcCardMdrBasisPoints));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.subtotalMinor, 48000);
      expect(env.bloc.state.discountMinor, 0);
      expect(env.bloc.state.taxMinor, 5280);
      expect(env.bloc.state.mdrMinor, 799);
      expect(env.bloc.state.totalMinor, 53280);

      env.bloc.add(const CartDiscountModeChanged(DiscountMode.member10));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.discountMinor, 4800);
      expect(env.bloc.state.netTaxableMinor, 43200);
      expect(env.bloc.state.taxMinor, 4752);
      expect(env.bloc.state.cashRoundingMinor, 0);
      expect(env.bloc.state.totalMinor, 47952);
    });

    test('handles SKU increment, decrement removal at 1, and distinct custom items', () async {
      final env = await setUpEnv();
      addTearDown(() async {
        await env.bloc.close();
        await env.heldDao.close();
        await env.db.close();
      });

      env.bloc
        ..add(const CartItemAdded(oatLatte))
        ..add(const CartItemAdded(oatLatte))
        ..add(
          const CartCustomItemAdded(
            unitPriceMinor: 15000,
            name: 'Extra Syrup',
            customNote: 'Less sweet',
          ),
        );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.items.length, 2);
      expect(env.bloc.state.items.first.quantity, 2);
      expect(env.bloc.state.items.last.sku, 'CUSTOM');
      expect(env.bloc.state.items.last.customNote, 'Less sweet');

      final latteLineId = env.bloc.state.items.first.id;
      env.bloc
        ..add(CartItemDecremented(latteLineId))
        ..add(CartItemDecremented(latteLineId));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.items.length, 1);
      expect(env.bloc.state.items.single.sku, 'CUSTOM');
    });

    test('parks, swaps on resume across terminal lock, and discards Held Orders', () async {
      final env = await setUpEnv();
      addTearDown(() async {
        await env.heldDao.close();
        await env.db.close();
      });

      env.bloc
        ..add(const CartItemAdded(oatLatte))
        ..add(const CartDiscountModeChanged(DiscountMode.member10))
        ..add(const CartOrderParked(note: 'Table 4'));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(env.bloc.state.isEmpty, isTrue);
      expect(env.bloc.state.heldOrdersCount, 1);
      final firstHeldId = env.bloc.state.lastParkedOrderId;
      expect(firstHeldId, isNotNull);

      await env.bloc.close();
      final unlockedBloc = CartBloc(
        heldOrderDao: env.heldDao,
        clock: env.clock,
        shiftId: shiftId,
        operatorId: 'op-supervisor-01',
      )..add(const CartStarted());
      addTearDown(unlockedBloc.close);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(unlockedBloc.state.heldOrdersCount, 1);

      unlockedBloc.add(const CartItemAdded(croissant));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      unlockedBloc.add(CartHeldOrderResumed(firstHeldId ?? ''));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(unlockedBloc.state.items.single.sku, 'BEV-LAT');
      expect(unlockedBloc.state.discountMode, DiscountMode.member10);
      expect(unlockedBloc.state.heldOrdersCount, 1);

      final swappedId = unlockedBloc.state.heldOrders.single.id;
      unlockedBloc.add(CartHeldOrderDiscarded(swappedId));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(unlockedBloc.state.heldOrdersCount, 0);
      expect(unlockedBloc.state.heldOrders, isEmpty);
    });
  });
}
