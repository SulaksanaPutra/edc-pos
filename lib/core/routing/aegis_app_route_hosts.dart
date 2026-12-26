import 'dart:async';

import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:aegistill_mpos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:aegistill_mpos/features/payment_execution/application/cash_settlement_journal.dart';
import 'package:aegistill_mpos/features/payment_execution/application/edc_card_phase.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/cash_tender_calculator_screen.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/dynamic_qris_execution_screen.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/edc_card_execution_screen.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/catalog_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/custom_amount_keypad_cubit.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/screens/pos_register_screen.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/custom_amount_keypad_pane.dart';
import 'package:aegistill_mpos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:aegistill_mpos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';
import 'package:aegistill_mpos/features/supervisor_console/presentation/widgets/operational_exception_desk.dart';
import 'package:aegistill_mpos/features/supervisor_console/presentation/widgets/supervisor_console_shell.dart';
import 'package:aegistill_mpos/features/supervisor_console/presentation/widgets/transaction_history_view.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:aegistill_mpos/ports/held_order_repository_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

/// Holds transient UI session and checkout handoff state across routes.
class AegisAppRouteCoordinator {
  ShiftSession? activeShift;
  CartState? pendingCartState;
  TenderType selectedTender = TenderType.cash;
  String? lastOrderId;
  int? lastPaidAmountMinor;
  String? lastRailLabel;
  int orderCounter = 1;

  String get shiftId => activeShift?.id ?? 'shift-staging-01';
  String get operatorId => activeShift?.ownerOperatorId ?? 'op-cashier-01';

  void setPendingCart(CartState cartState, TenderType tender) {
    pendingCartState = cartState;
    selectedTender = tender;
  }

  void recordPayment({
    required int amountMinor,
    required String railLabel,
  }) {
    final padded = orderCounter.toString().padLeft(4, '0');
    orderCounter += 1;
    lastOrderId = 'ORD-$padded';
    lastPaidAmountMinor = amountMinor;
    lastRailLabel = railLabel;
    pendingCartState = null;
  }
}

/// Hosts Screen 01A (`OpenShiftScreen`) with its [OpenShiftCubit].
class BootRouteHost extends StatelessWidget {
  const BootRouteHost({
    required this.locator,
    required this.coordinator,
    super.key,
  });

  final GetIt locator;
  final AegisAppRouteCoordinator coordinator;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OpenShiftCubit>(
      create: (_) {
        final cubit = OpenShiftCubit(
          walRepository: locator<WalRepositoryPort>(),
          attestationPort: locator<AttestationPort>(),
          dualClock: locator<DualClock>(),
          initialIdentity: const OpenShiftTerminalIdentity(
            storeName: 'Kala Roastery',
            branchCode: 'BALI-01',
            terminalId: 'POS-KALA-01',
          ),
          pinVerifier: locator.isRegistered<PinHashVerifier>()
              ? locator<PinHashVerifier>()
              : null,
        );
        unawaited(cubit.initialize());
        return cubit;
      },
      child: OpenShiftScreen(
        onAuthenticated: (shift) {
          coordinator.activeShift = shift;
          context.go(AegisRoutes.register);
        },
      ),
    );
  }
}

/// Hosts Screen 02A (`PosRegisterScreen`) with [CatalogBloc] and [CartBloc].
class RegisterRouteHost extends StatelessWidget {
  const RegisterRouteHost({
    required this.locator,
    required this.coordinator,
    required this.chaosEnabled,
    super.key,
  });

  final GetIt locator;
  final AegisAppRouteCoordinator coordinator;
  final bool chaosEnabled;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<CatalogBloc>(
          create: (_) =>
              CatalogBloc(walRepository: locator<WalRepositoryPort>())
                ..add(const CatalogLoadRequested()),
        ),
        BlocProvider<CartBloc>(
          create: (_) => CartBloc(
            heldOrderDao: locator<HeldOrderRepositoryPort>(),
            clock: locator<DualClock>(),
            shiftId: coordinator.shiftId,
            operatorId: coordinator.operatorId,
          )..add(const CartStarted()),
        ),
        BlocProvider<CustomAmountKeypadCubit>(create: (_) => CustomAmountKeypadCubit()),
      ],
      child: Builder(
        builder: (innerContext) {
          return PosRegisterScreen(
            storeName: 'Kala Roastery',
            registerLabel: 'Register 01',
            cashierShortName: 'Ayu P.',
            orderNumber: '#ORD-${coordinator.orderCounter.toString().padLeft(4, '0')}',
            onTitleTap: chaosEnabled ? () => innerContext.go(AegisRoutes.chaos) : null,
            onExceptionTap: () => innerContext.go(AegisRoutes.supervisor),
            onOfflineQueueTap: () => innerContext.go(AegisRoutes.receipt),
            onHoldOrder: () {
              innerContext.read<CartBloc>().add(const CartOrderParked());
            },
            keypadChild: const CustomAmountKeypadPane(),
            onSplitPayment: () {
              final cartState = innerContext.read<CartBloc>().state;
              coordinator.setPendingCart(cartState, TenderType.edcCard);
              innerContext.go(AegisRoutes.payment);
            },
            onCharge: () {
              final cartState = innerContext.read<CartBloc>().state;
              final totalMinor = cartState.pricing.totalMinor;
              unawaited(
                ChoosePaymentMethodModal.show(
                  context: innerContext,
                  orderNumber: '#ORD-${coordinator.orderCounter.toString().padLeft(4, '0')}',
                  totalDueMinor: totalMinor,
                  cashRoundingDeltaMinor: CashRoundingCalculator.roundingDeltaMinor(totalMinor),
                  dualClock: locator<DualClock>(),
                  onTenderSelected: (tender) {
                    Navigator.of(innerContext).pop();
                    coordinator.setPendingCart(cartState, tender);
                    innerContext.go(AegisRoutes.payment);
                  },
                  onOpenSplitPayment: () {
                    Navigator.of(innerContext).pop();
                    coordinator.setPendingCart(cartState, TenderType.edcCard);
                    innerContext.go(AegisRoutes.payment);
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Hosts Screen 03 (`CashTenderCalculatorScreen`, `DynamicQrisExecutionScreen`, or `EdcCardExecutionScreen`).
class PaymentRouteHost extends StatelessWidget {
  const PaymentRouteHost({
    required this.locator,
    required this.coordinator,
    super.key,
  });

  final GetIt locator;
  final AegisAppRouteCoordinator coordinator;

  @override
  Widget build(BuildContext context) {
    final pricing = coordinator.pendingCartState?.pricing;
    final grossMinusTax = pricing == null
        ? 0
        : (pricing.preRoundingTotalMinor - pricing.taxMinor);
    final taxMinor = pricing?.taxMinor ?? 0;
    final totalMinor = pricing?.totalMinor ?? 0;

    final body = switch (coordinator.selectedTender) {
      TenderType.cash => CashTenderCalculatorScreen(
        grossSalesMinor: grossMinusTax,
        taxMinor: taxMinor,
        onBack: () => context.go(AegisRoutes.register),
        onCompleteCashPayment: ({
          required int tenderedMinor,
          required int changeDueMinor,
          required CashSettlementJournal journal,
        }) {
          coordinator.recordPayment(amountMinor: journal.cashDebitMinor, railLabel: 'Cash');
          context.go(AegisRoutes.receipt);
        },
      ),
      TenderType.qris || TenderType.ewallet || TenderType.loyaltyWallet => DynamicQrisExecutionScreen(
        amountMinor: totalMinor,
        remainingTtlMs: 300000,
        canCheckStatus: true,
        onCheckStatus: () {
          coordinator.recordPayment(amountMinor: totalMinor, railLabel: 'QRIS');
          context.go(AegisRoutes.receipt);
        },
        onCancel: () => context.go(AegisRoutes.register),
      ),
      TenderType.edcCard => EdcCardExecutionScreen(
        amountMinor: totalMinor,
        phase: EdcCardPhase.waitingForCard,
        idempotencyKey: 'idem-${locator<DualClock>().monotonicMs}',
        onRetryWithIdempotencyKey: (_) {
          coordinator.recordPayment(amountMinor: totalMinor, railLabel: 'EDC Card');
          context.go(AegisRoutes.receipt);
        },
        onCancel: () => context.go(AegisRoutes.register),
      ),
    };

    return Scaffold(
      backgroundColor: AegisColors.surface,
      body: SafeArea(child: body),
    );
  }
}

/// Hosts Screen 04A (`ReceiptConfirmedScreen`).
class ReceiptRouteHost extends StatelessWidget {
  const ReceiptRouteHost({
    required this.coordinator,
    super.key,
  });

  final AegisAppRouteCoordinator coordinator;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AegisColors.surface,
      body: SafeArea(
        child: ReceiptConfirmedScreen(
          orderId: coordinator.lastOrderId ?? 'ORD-0001',
          amountMinor: coordinator.lastPaidAmountMinor ?? 0,
          railLabel: coordinator.lastRailLabel ?? 'Cash',
          printCount: 1,
          onStartNewSale: () => context.go(AegisRoutes.register),
        ),
      ),
    );
  }
}

/// Hosts Screen 05 (`SupervisorConsoleShell` with Exceptions, History, and EOD tabs).
class SupervisorRouteHost extends StatefulWidget {
  const SupervisorRouteHost({
    required this.coordinator,
    super.key,
  });

  final AegisAppRouteCoordinator coordinator;

  @override
  State<SupervisorRouteHost> createState() => _SupervisorRouteHostState();
}

class _SupervisorRouteHostState extends State<SupervisorRouteHost> {
  SupervisorTab _activeTab = SupervisorTab.exceptions;
  String _historyQuery = '';
  String _historyStatus = 'All';

  @override
  Widget build(BuildContext context) {
    final tabContent = switch (_activeTab) {
      SupervisorTab.exceptions => OperationalExceptionDesk(
        items: const [],
        onRequestSupervisorAction: (_) {},
      ),
      SupervisorTab.historyReversals => TransactionHistoryView(
        entries: const [],
        searchQuery: _historyQuery,
        selectedStatus: _historyStatus,
        onSearchChanged: (value) => setState(() => _historyQuery = value),
        onStatusSelected: (value) => setState(() => _historyStatus = value),
        onSelectEntry: (_) {},
        onOpenReceiptQrScan: () {},
      ),
      SupervisorTab.endOfDay => EndOfDayReconciliationView(
        batchNumber: widget.coordinator.activeShift?.batchNumber ?? 1,
        localWalTotalMinor: 0,
        edcBatchTotalMinor: 0,
        acquirerTotalMinor: 0,
        netVarianceMinor: 0,
        missingRrns: const [],
        expectedCashMinor: widget.coordinator.activeShift?.openingFloatMinor ?? 0,
        countedCashMinor: widget.coordinator.activeShift?.openingFloatMinor ?? 0,
        canSettleBatch: true,
        onSettleBatch: () => context.go(AegisRoutes.boot),
      ),
    };

    return Scaffold(
      backgroundColor: AegisColors.surface,
      body: SafeArea(
        child: SupervisorConsoleShell(
          batchNumber: widget.coordinator.activeShift?.batchNumber ?? 1,
          batchSettled: false,
          openExceptionCount: 0,
          activeTab: _activeTab,
          onSelectTab: (tab) => setState(() => _activeTab = tab),
          onBackToRegister: () => context.go(AegisRoutes.register),
          tabContent: tabContent,
        ),
      ),
    );
  }
}
