import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/application/cart_order_builder.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('CartBloc pricing & Held Order persistence', () {
    const shiftId = 'shift-pos-01';
    const operatorId = 'op-cashier-01';
    const oatLatte = CatalogItem(
      id: 'cat-bev-02',
      sku: 'BEV-LAT',
      name: 'Oat Latte',
      categoryId: 'cat-bev',
      categoryName: 'Beverages',
      unitPriceMinor: Money(48000, idr),
    );
    const croissant = CatalogItem(
      id: 'cat-pst-01',
      sku: 'PST-CRS',
      name: 'Butter Croissant',
      categoryId: 'cat-pst',
      categoryName: 'Pastries',
      unitPriceMinor: Money(38000, idr),
    );

    Future<({PosDatabase db, HeldOrderDao heldDao, FakeDualClock clock, CartBloc bloc})>
    setUpEnv() async {
      final db = PosDatabase(NativeDatabase.memory());
      final repo = WalDao(db);
      await repo.insertTerminalConfigIfAbsent(
        const TerminalConfig(
          moneySettings: idrStoreMoney,
          terminalId: 'POS-TEST-01',
          storeName: 'Test Store',
          branchCode: 'TEST-01',
          registerLabel: 'Register 01',
          defaultFloatMinor: Money(1500000, idr),
          inventoryTrackingEnabled: true,
        ),
      );
      await repo.insertOperatorIfAbsent(
        const Operator(
          id: operatorId,
          displayName: 'Test Cashier',
          shortName: 'Cashier',
          role: OperatorRole.staff,
          pinHash: 'sha256:cashier_test',
        ),
      );
      await repo.insertOperatorIfAbsent(
        const Operator(
          id: 'op-supervisor-01',
          displayName: 'Test Supervisor',
          shortName: 'Supervisor',
          role: OperatorRole.supervisor,
          pinHash: 'sha256:supervisor_test',
        ),
      );
      await repo.insertCatalogItemIfAbsent(oatLatte);
      await repo.insertCatalogItemIfAbsent(croissant);
      await repo.saveShiftSession(
        const ShiftSession(
          id: shiftId,
          terminalId: 'POS-TEST-01',
          batchNumber: 402,
          batchStatus: BatchStatus.open,
          ownerOperatorId: operatorId,
          activeOperatorId: operatorId,
          openingFloatMinor: Money(1500000, idr),
          status: ShiftStatus.open,
          openedAtServerMs: 1735000000000,
          openedAtMonotonicMs: 0,
        ),
      );
      final heldDao = HeldOrderDao(db);
      final clock = FakeDualClock();
      final bloc = CartBloc(
        settings: idrStoreMoney,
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
        await env.heldDao.dispose();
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
        await env.heldDao.dispose();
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
        await env.heldDao.dispose();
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
      final firstReceipt = env.bloc.state.heldOrders.single.receiptNumber;
      expect(firstReceipt, matches(RegExp(r'^\d{8}001$')));

      await env.bloc.close();
      final unlockedBloc = CartBloc(
        settings: idrStoreMoney,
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

      final swappedOrder = unlockedBloc.state.heldOrders.single;
      expect(swappedOrder.receiptNumber, matches(RegExp(r'^\d{8}002$')));
      final swappedId = swappedOrder.id;
      unlockedBloc.add(CartHeldOrderDiscarded(swappedId));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(unlockedBloc.state.heldOrdersCount, 0);
      expect(unlockedBloc.state.heldOrders, isEmpty);
    });

    test('reprices when tax changes and empties the cart when the currency changes', () async {
      final env = await setUpEnv();
      addTearDown(() async {
        await env.bloc.close();
        await env.heldDao.dispose();
        await env.db.close();
      });
      final untaxed = StoreMoneySettings.fromJson(
        idrStoreMoney.toJson()..['tax'] = const TaxRule(label: 'PPN', basisPoints: 0).toJson(),
      );

      env.bloc.add(const CartItemAdded(croissant));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.taxMinor, greaterThan(0));

      env.bloc.add(CartMoneySettingsChanged(untaxed));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.items, hasLength(1));
      expect(env.bloc.state.taxMinor, 0);

      env.bloc.add(const CartMoneySettingsChanged(usdStoreMoney));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(env.bloc.state.items, isEmpty);
      expect(env.bloc.state.pricing.totalMinor, const Money(0, usd));
    });

    test('formats held order IDs as YYYYMMDD + 3-digit sequence without # prefix', () {
      final dec27Utc = DateTime.utc(2026, 12, 27, 10).millisecondsSinceEpoch;
      expect(
        CartOrderBuilder.formatHeldOrderId(
          epochMs: dec27Utc,
          sequence: 1,
          offsetOverride: Duration.zero,
        ),
        '20261227001',
      );
      expect(
        CartOrderBuilder.formatHeldOrderId(
          epochMs: dec27Utc,
          sequence: 2,
          offsetOverride: Duration.zero,
        ),
        '20261227002',
      );
      expect(
        CartOrderBuilder.formatHeldOrderId(
          epochMs: dec27Utc,
          sequence: 12,
          offsetOverride: Duration.zero,
        ),
        '20261227012',
      );
      expect(
        CartOrderBuilder.formatHeldOrderId(
          epochMs: dec27Utc,
          sequence: 100,
          offsetOverride: Duration.zero,
        ),
        '20261227100',
      );

      final rolloverUtc = DateTime.utc(2026, 12, 27, 17).millisecondsSinceEpoch;
      expect(
        CartOrderBuilder.formatHeldOrderId(
          epochMs: rolloverUtc,
          sequence: 1,
          offsetOverride: const Duration(hours: 8),
        ),
        '20261228001',
      );
    });
  });
}
