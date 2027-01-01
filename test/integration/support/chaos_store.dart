import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:pos/adapters/gateway/sandbox_payment_gateway_adapter.dart';
import 'package:pos/adapters/printer/simulated_esc_pos_printer_adapter.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/payment_execution/application/split_payment_closer.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import '../../unit/support/store_money_fixtures.dart';

final class ChaosStore {
  ChaosStore._(this._file, this.db) : wal = WalDao(db);

  static Future<ChaosStore> open() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final folder = Directory.systemTemp.createTempSync('pos_chaos');
    final file = File('${folder.path}/pos.db');
    final store = ChaosStore._(file, _openDatabase(file));
    addTearDown(() async {
      await store.db.close();
      folder.deleteSync(recursive: true);
    });
    await seedStore(store.db, operators: <Operator>[supervisor]);
    await store.wal.saveShiftSession(store.shift);
    store._signIn();
    return store;
  }

  static final Operator supervisor = Operator(
    id: 'op-sup',
    displayName: 'Supervisor',
    shortName: 'Super',
    role: OperatorRole.supervisor,
    pinHash: Sha256Hasher.digestHex('op-sup:123456'),
  );

  static PosDatabase _openDatabase(File file) => PosDatabase(
    NativeDatabase(
      file,
      setup: (raw) => raw
        ..execute('PRAGMA journal_mode = WAL')
        ..execute('PRAGMA busy_timeout = 5000'),
    ),
  );

  final File _file;
  final FaultInjectionRegistry faults = FaultInjectionRegistry();
  final SimulatedEscPosPrinterAdapter printer = SimulatedEscPosPrinterAdapter();
  late final SimulatedHalEdcAdapter edc = SimulatedHalEdcAdapter(
    currency: idr,
    faultRegistry: faults,
  );
  late final SandboxPaymentGatewayAdapter gateway = SandboxPaymentGatewayAdapter(
    currency: idr,
    faultRegistry: faults,
  );

  PosDatabase db;
  WalDao wal;
  FakeDualClock clock = FakeDualClock();
  AppRouteCoordinator coordinator = AppRouteCoordinator();

  final ShiftSession shift = ShiftSession(
    id: 'shift-1',
    terminalId: idrTerminalConfig.terminalId,
    batchNumber: 1,
    batchStatus: BatchStatus.open,
    ownerOperatorId: supervisor.id,
    activeOperatorId: supervisor.id,
    openingFloatMinor: zeroIdr,
    status: ShiftStatus.open,
    openedAtServerMs: 1735000000000,
    openedAtMonotonicMs: 0,
  );

  void _signIn() => coordinator =
      AppRouteCoordinator(sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig))
        ..activeOperator = supervisor
        ..activeShift = shift;

  Future<void> losePowerAndRestart() async {
    await db.close();
    db = _openDatabase(_file);
    wal = WalDao(db);
    clock = FakeDualClock(initialServerSyncedMs: clock.serverSyncedMs + 60000);
    _signIn();
  }

  EdcPaymentExecutionBloc startCard(int amountMinor) {
    final bloc = EdcPaymentExecutionBloc(
      edcDriver: edc,
      walRepository: wal,
      buildPayment: (key) => coordinator.buildPendingPayment(
        walRepository: wal,
        clock: clock,
        amountMinor: amountMinor,
        tenderType: TenderType.edcCard,
        idempotencyKey: key,
      ),
      clock: clock,
      amountMinor: Money(amountMinor, idr),
    );
    addTearDown(bloc.close);
    return bloc..add(const EdcPaymentExecutionSaleStarted());
  }

  QrisPaymentExecutionBloc startQris(int amountMinor) {
    final bloc = QrisPaymentExecutionBloc(
      paymentGateway: gateway,
      clock: clock,
      walRepository: wal,
      buildPayment: (key) => coordinator.buildPendingPayment(
        walRepository: wal,
        clock: clock,
        amountMinor: amountMinor,
        tenderType: TenderType.qris,
        idempotencyKey: key,
      ),
      tenderType: TenderType.qris,
      amountMinor: Money(amountMinor, idr),
      pollInterval: const Duration(milliseconds: 5),
      countdownInterval: const Duration(milliseconds: 5),
    );
    addTearDown(bloc.close);
    return bloc..add(const QrisPaymentExecutionAuthorizationStarted());
  }

  Future<void> finishCard(EdcPaymentExecutionState state) => coordinator.recordAndPersistPayment(
    walRepository: wal,
    clock: clock,
    amountMinor: state.amountMinor,
    tenderType: TenderType.edcCard,
    savedPayment: state.savedPayment,
    approvalCode: state.approvedFrame?.approvalCode,
    rrn: state.approvedFrame?.stan,
  );

  Future<void> letBankTakeMoneyFor(PaymentLeg leg) => gateway.authorize(
    GatewayPaymentRequest(
      orderId: leg.orderId,
      paymentLegId: leg.id,
      idempotencyKey: leg.idempotencyKey,
      tenderType: leg.tenderType,
      amountMinor: leg.amountMinor,
    ),
  );

  Future<void> sellForCash(int amountMinor) => coordinator.recordAndPersistPayment(
    walRepository: wal,
    clock: clock,
    amountMinor: amountMinor,
    tenderType: TenderType.cash,
  );

  Future<SplitPaymentClosure> closeSplit(String orderId) => SplitPaymentCloser(
    walRepository: wal,
    paymentGateway: gateway,
    dualClock: clock,
    cashRoundingStep: idrStoreMoney.cashRoundingStep,
  ).close(orderId);

  Future<BootRecoveryState> checkUnfinishedPayments() async {
    final bloc = BootRecoveryBloc(
      walRepository: wal,
      paymentGateway: gateway,
      dualClock: clock,
      terminalId: idrTerminalConfig.terminalId,
      closeSplitPayment: (orderId) async =>
          await closeSplit(orderId) != SplitPaymentClosure.unconfirmed,
      autoStartTicker: false,
    )..add(const BootRecoveryWalScanned());
    await settle();
    bloc.add(const BootRecoveryLegReconciliationRequested());
    await settle();
    await bloc.close();
    return bloc.state;
  }

  Future<CheckoutSagaState> runSplit(String orderId, List<TenderType> tenders) async {
    final bloc = await _startSplit(orderId, tenders);
    await bloc.close();
    return bloc.state;
  }

  Future<CheckoutSagaState> runSplitUntilPowerLoss(String orderId, List<TenderType> tenders) async {
    final bloc = await _startSplit(orderId, tenders);
    addTearDown(bloc.close);
    await losePowerAndRestart();
    return bloc.state;
  }

  Future<CheckoutSagaBloc> _startSplit(String orderId, List<TenderType> tenders) async {
    final total = Money(10000 * tenders.length, idr);
    final nowMs = clock.serverSyncedMs;
    await wal.commitOrderAndLegs(
      order: Order(
        id: orderId,
        receiptNumber: '#$orderId',
        shiftId: shift.id,
        operatorId: supervisor.id,
        subtotalMinor: total,
        discountMode: DiscountMode.none,
        discountMinor: zeroIdr,
        netTaxableMinor: total,
        tax: idrTax,
        taxMinor: zeroIdr,
        cashRoundingMinor: zeroIdr,
        mdrMinor: zeroIdr,
        totalMinor: total,
        refundableRemainingMinor: total,
        status: OrderStatus.locked,
        version: 1,
        createdAtServerMs: nowMs,
        updatedAtServerMs: nowMs,
      ),
      lineItems: const [],
      legs: <PaymentLeg>[
        for (final (index, tender) in tenders.indexed)
          PaymentLeg(
            id: '$orderId-leg-$index',
            orderId: orderId,
            legIndex: index,
            idempotencyKey: '$orderId-key-$index',
            tenderType: tender,
            amountMinor: const Money(10000, idr),
            fsmState: PaymentLegState.initiated,
            fsmRank: PaymentLegState.initiated.rank,
            serverEventSeq: 0,
            createdAtServerMs: nowMs,
            updatedAtServerMs: nowMs,
          ),
      ],
    );
    final bloc = CheckoutSagaBloc(
      walRepository: wal,
      paymentGateway: gateway,
      edcDriver: edc,
      dualClock: clock,
      cashRoundingStep: idrStoreMoney.cashRoundingStep,
    )..add(CheckoutSagaLoaded(orderId: orderId));
    await settle();
    bloc.add(const CheckoutSagaStarted());
    await settle();
    return bloc;
  }

  Future<List<Order>> orders() async {
    final ids = await db.select(db.orders).map((row) => row.id).get();
    return <Order>[for (final id in ids) (await wal.getOrderById(id))!];
  }

  Future<Money> bookedSales() async {
    var debit = zeroIdr;
    var credit = zeroIdr;
    var sales = zeroIdr;
    for (final order in await orders()) {
      final entries = await wal.getLedgerEntriesForOrder(order.id);
      for (final entry in entries) {
        debit += entry.debitMinor;
        credit += entry.creditMinor;
      }
      if (order.status == OrderStatus.paid) {
        sales += order.totalMinor;
        expect(entries, isNotEmpty, reason: 'paid order ${order.id} is missing from the books');
      }
    }
    expect(debit, credit, reason: 'the books must balance');
    return sales;
  }

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 80));
}
