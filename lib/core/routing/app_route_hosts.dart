import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/cart_addon_capability.dart';
import 'package:pos/core/capabilities/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/register_capability_context.dart';
import 'package:pos/core/capabilities/register_header_action_capability.dart';
import 'package:pos/core/capabilities/register_search_action_capability.dart';
import 'package:pos/core/capabilities/register_workspace_tab_capability.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_anchored_popover.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_destructive_button.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/checkout_cart_line.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/database_sync_health_section.dart';
import 'package:pos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lock_modal.dart';
import 'package:pos/features/payment_execution/application/cash_rounding_calculator.dart';
import 'package:pos/features/payment_execution/application/cash_settlement_journal.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/application/payment_method_policy.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart';
import 'package:pos/features/payment_execution/presentation/widgets/cash_tender_calculator_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/features/payment_execution/presentation/widgets/dynamic_qris_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/edc_card_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/saga_stepper.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/receipt_offline/presentation/bloc/receipt_host_bloc.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/offline_queue_modal.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';
import 'package:pos/features/register/application/bloc_register_cart_gateway.dart';
import 'package:pos/features/register/application/cart_order_builder.dart';
import 'package:pos/features/register/application/register_workspace_tab_item.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/bloc/custom_amount_keypad_bloc.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/calculation_details_popover.dart';
import 'package:pos/features/register/presentation/widgets/cashier_session_popover.dart';
import 'package:pos/features/register/presentation/widgets/self_checkout_assistance_modal.dart';
import 'package:pos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/operational_exception_desk.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/supervisor_console_shell.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_detail_drawer.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_history_view.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/digital_receipt_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class AppRouteCoordinator extends ChangeNotifier {
  AppRouteCoordinator({
    AccessMode initialAccessMode = AccessMode.cashierAdmin,
    SessionContext? sessionContext,
  }) : _accessMode = initialAccessMode,
       sessionContext = sessionContext ?? SessionContext() {
    this.sessionContext.addListener(notifyListeners);
  }

  final SessionContext sessionContext;
  AccessMode _accessMode;
  SelfCheckoutSession? _activeSelfCheckoutSession;
  CartState? pendingCartState;
  TenderType selectedTender = TenderType.cash;
  bool isSplitCheckout = false;
  String? lastOrderId;
  int? lastPaidAmountMinor;
  int lastDepositPaidMinor = 0;
  Booking? lastBooking;
  String? lastRailLabel;
  Order? lastOrder;
  List<OrderLineItem> lastOrderItems = const <OrderLineItem>[];
  String? lastApprovalCode;
  String? lastMaskedPan;
  int orderCounter = 1;
  int totalSalesMinor = 0;
  int nextBatchNumber = 1;
  final List<TransactionHistoryEntry> recordedHistory = <TransactionHistoryEntry>[];

  ShiftSession? get activeShift => sessionContext.activeShift;
  set activeShift(ShiftSession? value) => sessionContext.setActiveShift(value);

  Operator? get activeOperator => sessionContext.activeOperator;
  set activeOperator(Operator? value) => sessionContext.setActiveOperator(value);

  TerminalConfig? get terminalConfig => sessionContext.terminalConfig;
  set terminalConfig(TerminalConfig? value) => sessionContext.setTerminalConfig(value);

  AccessMode get accessMode => _accessMode;
  set accessMode(AccessMode value) {
    if (_accessMode == value) {
      return;
    }
    _accessMode = value;
    notifyListeners();
  }

  SelfCheckoutSession? get activeSelfCheckoutSession => _activeSelfCheckoutSession;
  set activeSelfCheckoutSession(SelfCheckoutSession? value) {
    if (_activeSelfCheckoutSession == value) {
      return;
    }
    _activeSelfCheckoutSession = value;
    notifyListeners();
  }

  bool get isGuestSelfCheckout => _accessMode.isSelfCheckout;
  set isGuestSelfCheckout(bool value) {
    accessMode = value ? AccessMode.selfCheckout : AccessMode.cashierAdmin;
  }

  String get shiftId => activeShift?.id ?? '';
  String get operatorId => activeOperator?.id ?? activeShift?.activeOperatorId ?? '';

  void clearSession() {
    _accessMode = AccessMode.cashierAdmin;
    _activeSelfCheckoutSession = null;
    pendingCartState = null;
    sessionContext.clearActiveSession();
  }

  void setPendingCart(CartState cartState, TenderType tender, {bool isSplit = false}) {
    pendingCartState = cartState;
    selectedTender = tender;
    isSplitCheckout = isSplit;
    notifyListeners();
  }

  @override
  void dispose() {
    sessionContext.removeListener(notifyListeners);
    super.dispose();
  }

  String peekNextOrderId({DualClock? clock}) {
    final epochMs = clock?.serverSyncedMs ?? DateTime.now().millisecondsSinceEpoch;
    return CartOrderBuilder.formatHeldOrderId(epochMs: epochMs, sequence: orderCounter);
  }

  Future<void> recordAndPersistPayment({
    required WalRepositoryPort walRepository,
    required DualClock clock,
    required int amountMinor,
    required String railLabel,
    required TenderType tenderType,
    String? idempotencyKey,
    String? gatewayIntentId,
    String? approvalCode,
    String? rrn,
    String? maskedPan,
    String? cardTokenHash,
  }) async {
    final wallMs = clock.serverSyncedMs;
    final orderId = CartOrderBuilder.formatHeldOrderId(epochMs: wallMs, sequence: orderCounter);
    orderCounter += 1;
    lastOrderId = orderId;
    lastPaidAmountMinor = amountMinor;
    lastDepositPaidMinor = pendingCartState?.depositPaidMinor ?? 0;
    lastBooking = pendingCartState?.activeBooking;
    lastRailLabel = railLabel;
    totalSalesMinor += amountMinor;

    final nowMs = clock.monotonicMs;
    final pricing = pendingCartState?.pricing;

    final order = Order(
      id: orderId,
      receiptNumber: '#$orderId',
      shiftId: shiftId,
      operatorId: operatorId,
      subtotalMinor: pricing?.subtotalMinor ?? Money(amountMinor),
      discountMode: pricing?.discountMode ?? DiscountMode.none,
      discountMinor: pricing?.discountMinor ?? Money.zero,
      netTaxableMinor: pricing?.netTaxableMinor ?? Money(amountMinor),
      taxMinor: pricing?.taxMinor ?? Money.zero,
      cashRoundingMinor: pricing?.cashRoundingMinor ?? Money.zero,
      mdrMinor: pricing?.mdrMinor ?? Money.zero,
      totalMinor: Money(amountMinor),
      refundableRemainingMinor: Money(amountMinor),
      status: OrderStatus.paid,
      version: 1,
      createdAtServerMs: wallMs,
      updatedAtServerMs: wallMs,
    );

    final leg = PaymentLeg(
      id: 'leg-$orderId-1',
      orderId: orderId,
      legIndex: 1,
      idempotencyKey: idempotencyKey ?? 'idem-$orderId-$nowMs',
      tenderType: tenderType,
      amountMinor: Money(amountMinor),
      fsmState: PaymentLegState.paid,
      fsmRank: PaymentLegState.paid.rank,
      serverEventSeq: 1,
      gatewayIntentId: gatewayIntentId,
      approvalCode: approvalCode,
      maskedPan: maskedPan,
      cardTokenHash: cardTokenHash,
      createdAtServerMs: wallMs,
      updatedAtServerMs: wallMs,
    );

    final cartItems = pendingCartState?.items ?? const <CartLineItem>[];
    final items = <OrderLineItem>[
      for (var index = 0; index < cartItems.length; index++)
        OrderLineItem(
          id: '$orderId-line-${index + 1}',
          orderId: orderId,
          catalogItemId: cartItems[index].catalogItemId,
          sku: cartItems[index].sku,
          name: cartItems[index].name,
          unitPriceMinor: Money(cartItems[index].unitPriceMinor),
          quantity: cartItems[index].quantity,
          lineTotalMinor: Money(cartItems[index].lineTotalMinor),
          customNote: cartItems[index].customNote,
        ),
    ];

    await walRepository.commitOrderAndLegs(order: order, lineItems: items, legs: <PaymentLeg>[leg]);
    lastOrder = order;
    lastOrderItems = List<OrderLineItem>.unmodifiable(items);
    lastApprovalCode = approvalCode;
    lastMaskedPan = maskedPan;
    await walRepository.appendLedgerBatch(<LedgerEntry>[
      LedgerEntry(
        id: 'led-$orderId-1',
        journalBatchId: 'batch-$orderId',
        orderId: orderId,
        paymentLegId: leg.id,
        accountCode: tenderType == TenderType.cash
            ? AccountCode.cash
            : AccountCode.merchantClearing,
        debitMinor: Money(amountMinor),
        creditMinor: Money.zero,
        entryType: LedgerEntryType.capture,
        entryHash: 'hash-$orderId-1',
        createdAtServerMs: wallMs,
      ),
      LedgerEntry(
        id: 'led-$orderId-2',
        journalBatchId: 'batch-$orderId',
        orderId: orderId,
        paymentLegId: leg.id,
        accountCode: AccountCode.grossSales,
        debitMinor: Money.zero,
        creditMinor: Money(amountMinor),
        entryType: LedgerEntryType.capture,
        entryHash: 'hash-$orderId-2',
        createdAtServerMs: wallMs,
      ),
    ]);

    recordedHistory.insert(
      0,
      TransactionHistoryEntry(
        orderId: orderId,
        rrn: rrn ?? gatewayIntentId ?? '-',
        authCode: approvalCode ?? '-',
        maskedPan: maskedPan ?? '-',
        railLabel: railLabel,
        statusLabel: 'Settled',
        amountMinor: amountMinor,
        timestampLabel: 'Just now',
      ),
    );
    pendingCartState = null;
    notifyListeners();
  }

  void recordCompletedSaga({
    required Order order,
    required List<PaymentLeg> legs,
    required String railLabel,
  }) {
    final displayOrderId = peekNextOrderId();
    orderCounter += 1;
    lastOrderId = displayOrderId;
    lastPaidAmountMinor = order.totalMinor.minor;
    lastDepositPaidMinor = pendingCartState?.depositPaidMinor ?? 0;
    lastBooking = pendingCartState?.activeBooking;
    lastRailLabel = railLabel;
    totalSalesMinor += order.totalMinor.minor;

    String? firstApproval;
    String? firstPan;
    String? firstIntent;
    for (final leg in legs) {
      firstApproval ??= leg.approvalCode;
      firstPan ??= leg.maskedPan;
      firstIntent ??= leg.gatewayIntentId;
    }

    final cartItems = pendingCartState?.items ?? const <CartLineItem>[];
    lastOrder = order;
    lastOrderItems = List<OrderLineItem>.unmodifiable(<OrderLineItem>[
      for (var index = 0; index < cartItems.length; index++)
        OrderLineItem(
          id: '$displayOrderId-line-${index + 1}',
          orderId: displayOrderId,
          catalogItemId: cartItems[index].catalogItemId,
          sku: cartItems[index].sku,
          name: cartItems[index].name,
          unitPriceMinor: Money(cartItems[index].unitPriceMinor),
          quantity: cartItems[index].quantity,
          lineTotalMinor: Money(cartItems[index].lineTotalMinor),
          customNote: cartItems[index].customNote,
        ),
    ]);
    lastApprovalCode = firstApproval;
    lastMaskedPan = firstPan;

    recordedHistory.insert(
      0,
      TransactionHistoryEntry(
        orderId: displayOrderId,
        rrn: firstIntent ?? '-',
        authCode: firstApproval ?? '-',
        maskedPan: firstPan ?? '-',
        railLabel: railLabel,
        statusLabel: 'Settled',
        amountMinor: order.totalMinor.minor,
        timestampLabel: 'Just now',
      ),
    );
    pendingCartState = null;
    notifyListeners();
  }
}

Future<void> _confirmAndHardRepopulateSqlite(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator,
) async {
  if (!locator.isRegistered<MasterDataSyncPort>()) {
    return;
  }
  final confirmed = await PosModalSheet.show<bool>(
    context: context,
    title: 'Hard Repopulate SQLite',
    maxWidth: 460,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'This will wipe all local SQLite tables (shifts, orders, catalog, operators) '
          'and re-fetch fresh master data from the BFF API. Continue?',
          style: PosTypography.bodyMd,
        ),
        const SizedBox(height: Spacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PosSecondaryButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: PosDestructiveButton(
                label: 'Hard Repopulate',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return;
  }

  final masterDataSync = locator<MasterDataSyncPort>();
  final result = await SqliteReprovisionProgressDialog.runWithProgress(
    context: context,
    masterDataSync: masterDataSync,
    action: masterDataSync.hardRepopulateDatabase,
  );
  if (!context.mounted) {
    return;
  }

  PosToast.show(
    context,
    message: result.succeeded
        ? 'SQLite hard repopulated (${result.catalogItemCount} items, ${result.operatorCount} operators).'
        : (result.errorMessage ?? 'Hard repopulate failed.'),
    tone: result.succeeded ? PosToastTone.success : PosToastTone.warning,
  );

  if (result.succeeded && coordinator.activeShift != null) {
    coordinator.clearSession();
    context.go(Routes.boot);
  }
}

Future<void> _showTerminalHealthSheet(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator,
) async {
  final walRepository = locator<WalRepositoryPort>();
  final attestation = locator<AttestationPort>();
  final edcDriver = locator<EdcDriverPort>();
  final printer = locator<ReceiptPrinterPort>();
  final masterDataSync = locator.isRegistered<MasterDataSyncPort>()
      ? locator<MasterDataSyncPort>()
      : null;

  final integrityNotifier = ValueNotifier<TerminalIntegritySnapshot>(
    const TerminalIntegritySnapshot.nominal(),
  );
  final peripheralNotifier = ValueNotifier<PeripheralHealthSnapshot>(
    const PeripheralHealthSnapshot.nominal(),
  );
  final syncStatusNotifier = masterDataSync == null
      ? null
      : ValueNotifier<RealtimeSyncStatus>(masterDataSync.currentRealtimeStatus);
  final syncSub = masterDataSync?.realtimeStatusStream.listen((status) {
    syncStatusNotifier?.value = status;
  });

  Future<void> runCheck() async {
    final attResult = await attestation.verifyIntegrity();
    final unresolved = await walRepository.getUnresolvedLegs();
    final edcConnected = await edcDriver.checkConnection();
    final printerStatus = await printer.getStatus();
    final activePrinter = await printer.getActivePrinter();
    integrityNotifier.value = TerminalIntegritySnapshot(
      deviceIntegrity: attResult.isDeviceTrusted
          ? IntegrityCheckStatus.verified
          : IntegrityCheckStatus.failed,
      hardwareSimBinding: attResult.isSimBound
          ? IntegrityCheckStatus.verified
          : IntegrityCheckStatus.failed,
      serverClockDriftMs: attResult.deviceClockDriftMs,
      walUnresolvedCount: unresolved.length,
      attestationTtlHours: 24,
    );
    peripheralNotifier.value = PeripheralHealthSnapshot(
      edcStatus: edcConnected ? EdcHealthStatus.connected : EdcHealthStatus.disconnected,
      edcModelLabel: edcConnected ? 'Connected EDC Terminal' : 'EDC Terminal Offline',
      printerStatus: printerStatus,
      printerModelLabel: activePrinter?.name ?? 'ESC/POS',
    );
  }

  unawaited(runCheck());
  await TerminalHealthModal.show(
    context: context,
    integrityListenable: integrityNotifier,
    peripheralsListenable: peripheralNotifier,
    onRunQuickCheck: () => unawaited(runCheck()),
    extraSection: syncStatusNotifier != null && masterDataSync != null
        ? DatabaseSyncHealthSection(
            statusListenable: syncStatusNotifier,
            onSyncNow: () => unawaited(masterDataSync.syncMasterData()),
            onHardRepopulateSqlite: () {
              Navigator.of(context).maybePop();
              unawaited(_confirmAndHardRepopulateSqlite(context, locator, coordinator));
            },
          )
        : null,
  );
  await syncSub?.cancel();
  syncStatusNotifier?.dispose();
  integrityNotifier.dispose();
  peripheralNotifier.dispose();
}

class BootRouteHost extends StatefulWidget {
  const BootRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<BootRouteHost> createState() => _BootRouteHostState();
}

class _BootRouteHostState extends State<BootRouteHost> {
  late final OpenShiftBloc _openShiftBloc;
  StreamSubscription<SyncResult>? _syncSubscription;

  @override
  void initState() {
    super.initState();
    _openShiftBloc = OpenShiftBloc(
      walRepository: widget.locator<WalRepositoryPort>(),
      attestationPort: widget.locator<AttestationPort>(),
      dualClock: widget.locator<DualClock>(),
      initialIdentity: const OpenShiftTerminalIdentity(
        storeName: '',
        branchCode: '',
        terminalId: '',
      ),
      nextBatchNumber: widget.coordinator.nextBatchNumber,
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
    );
    _openShiftBloc.add(const OpenShiftInitialized());
    if (widget.locator.isRegistered<MasterDataSyncPort>()) {
      _syncSubscription = widget.locator<MasterDataSyncPort>().dataChangedStream.listen((_) {
        if (mounted && !_openShiftBloc.isClosed) {
          _openShiftBloc.add(const OpenShiftInitialized());
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(_syncSubscription?.cancel());
    unawaited(_openShiftBloc.close());
    super.dispose();
  }

  Future<void> _enterGuestSelfCheckout(BuildContext context) async {
    try {
      final wal = widget.locator<WalRepositoryPort>();
      final clock = widget.locator<DualClock>();
      final masterDataSync = widget.locator.isRegistered<MasterDataSyncPort>()
          ? widget.locator<MasterDataSyncPort>()
          : null;

      final config = masterDataSync != null
          ? await masterDataSync.ensureGuestSelfCheckoutReady()
          : await wal.getTerminalConfig();
      final guestOperator = masterDataSync?.guestSelfCheckoutOperator;
      if (config == null || guestOperator == null) {
        if (context.mounted) {
          PosToast.show(
            context,
            message: 'Terminal is not provisioned for self-checkout yet.',
            tone: PosToastTone.warning,
          );
        }
        return;
      }

      final existingShift = await wal.getActiveShift();
      final ShiftSession shift;
      if (existingShift != null && existingShift.status != ShiftStatus.closed) {
        shift = existingShift;
      } else {
        final nowWallMs = clock.serverSyncedMs;
        final nowMonoMs = clock.monotonicMs;
        shift = ShiftSession(
          id: 'guest-shift-$nowMonoMs',
          terminalId: config.terminalId,
          batchNumber: widget.coordinator.nextBatchNumber,
          batchStatus: BatchStatus.open,
          ownerOperatorId: guestOperator.id,
          activeOperatorId: guestOperator.id,
          openingFloatMinor: Money.zero,
          status: ShiftStatus.open,
          openedAtServerMs: nowWallMs,
          openedAtMonotonicMs: nowMonoMs,
        );
        await wal.saveShiftSession(shift);
      }

      widget.coordinator
        ..isGuestSelfCheckout = true
        ..activeShift = shift
        ..activeOperator = guestOperator
        ..terminalConfig = config;

      if (context.mounted) {
        context.go(Routes.register);
      }
    } on Object {
      if (context.mounted) {
        PosToast.show(
          context,
          message: 'Could not open self-checkout. Please try again.',
          tone: PosToastTone.warning,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OpenShiftBloc>.value(
      value: _openShiftBloc,
      child: OpenShiftScreen(
        onOpenTerminalHealth: () =>
            unawaited(_showTerminalHealthSheet(context, widget.locator, widget.coordinator)),
        onGuestSelfCheckout: () => unawaited(_enterGuestSelfCheckout(context)),
        onScanOperatorBadge: (scanContext) async {
          final operators = await widget.locator<WalRepositoryPort>().getActiveOperators();
          if (!scanContext.mounted) {
            return null;
          }
          final result = await BarcodeAndQrScannerModal.show(
            context: scanContext,
            mode: ScannerMode.operatorBadgeScan,
            operators: operators,
            onScanResult: (res) => Navigator.of(scanContext).pop(res),
            onClose: () => Navigator.of(scanContext).pop(),
          );
          return result?.rawPayload;
        },
        onAuthenticated: (shift) async {
          widget.coordinator
            ..isGuestSelfCheckout = false
            ..activeShift = shift;
          final wal = widget.locator<WalRepositoryPort>();
          widget.coordinator.terminalConfig = await wal.getTerminalConfig();
          final operators = await wal.getActiveOperators();
          widget.coordinator.activeOperator = operators
              .where((op) => op.id == shift.activeOperatorId)
              .firstOrNull;
          if (context.mounted) {
            context.go(Routes.register);
          }
        },
      ),
    );
  }
}

class RegisterRouteHost extends StatefulWidget {
  const RegisterRouteHost({
    required this.locator,
    required this.coordinator,
    required this.chaosEnabled,
    super.key,
  });

  final GetIt locator;
  final AppRouteCoordinator coordinator;
  final bool chaosEnabled;

  @override
  State<RegisterRouteHost> createState() => _RegisterRouteHostState();
}

class _RegisterRouteHostState extends State<RegisterRouteHost> {
  int _exceptionCount = 0;
  int _offlineCount = 0;
  bool _isSessionMenuOpen = false;
  String _storeName = '';
  String _registerLabel = '';
  String _terminalId = '';
  late final CatalogBloc _catalogBloc;
  StreamSubscription<SyncResult>? _syncSubscription;

  @override
  void initState() {
    super.initState();
    _catalogBloc = CatalogBloc(walRepository: widget.locator<WalRepositoryPort>())
      ..add(const CatalogLoadRequested());
    final cachedConfig = widget.coordinator.terminalConfig;
    if (cachedConfig != null) {
      _storeName = cachedConfig.storeName;
      _registerLabel = cachedConfig.registerLabel;
      _terminalId = cachedConfig.terminalId;
    }
    unawaited(_refreshCounters());
    if (widget.coordinator.accessMode.isSelfCheckout) {
      unawaited(_ensureSelfCheckoutSession());
    }
    if (widget.locator.isRegistered<MasterDataSyncPort>()) {
      _syncSubscription = widget.locator<MasterDataSyncPort>().dataChangedStream.listen((_) {
        if (!mounted) {
          return;
        }
        if (!_catalogBloc.isClosed) {
          _catalogBloc.add(const CatalogLoadRequested());
        }
        unawaited(_refreshCounters());
      });
    }
  }

  @override
  void dispose() {
    unawaited(_syncSubscription?.cancel());
    unawaited(_catalogBloc.close());
    super.dispose();
  }

  Future<void> _refreshCounters() async {
    final wal = widget.locator<WalRepositoryPort>();
    final config = await wal.getTerminalConfig();
    final exceptions = await wal.getOpenExceptions();
    final offline = await wal.getOfflineQueue();
    if (!mounted) {
      return;
    }
    setState(() {
      if (config != null) {
        widget.coordinator.terminalConfig = config;
        _storeName = config.storeName;
        _registerLabel = config.registerLabel;
        _terminalId = config.terminalId;
      }
      _exceptionCount = exceptions.length;
      _offlineCount = offline.length;
    });
  }

  String _formatUptime(int elapsedMs) {
    final totalSeconds = (elapsedMs < 0 ? 0 : elapsedMs) ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}m';
    }
    if (minutes > 0) {
      return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
    }
    return '${seconds}s';
  }

  Future<void> _ensureSelfCheckoutSession() async {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final masterDataSync = widget.locator.isRegistered<MasterDataSyncPort>()
        ? widget.locator<MasterDataSyncPort>()
        : null;

    if (widget.coordinator.activeShift == null) {
      final config = masterDataSync != null
          ? await masterDataSync.ensureGuestSelfCheckoutReady()
          : await wal.getTerminalConfig();
      final guestOperator = masterDataSync?.guestSelfCheckoutOperator;
      if (config == null || guestOperator == null) {
        if (mounted) {
          PosToast.show(
            context,
            message: 'Terminal is not provisioned for self-checkout yet.',
            tone: PosToastTone.warning,
          );
        }
        return;
      }
      final existingShift = await wal.getActiveShift();
      final ShiftSession shift;
      if (existingShift != null && existingShift.status != ShiftStatus.closed) {
        shift = existingShift;
      } else {
        shift = ShiftSession(
          id: 'guest-shift-${clock.monotonicMs}',
          terminalId: config.terminalId,
          batchNumber: widget.coordinator.nextBatchNumber,
          batchStatus: BatchStatus.open,
          ownerOperatorId: guestOperator.id,
          activeOperatorId: guestOperator.id,
          openingFloatMinor: Money.zero,
          status: ShiftStatus.open,
          openedAtServerMs: clock.serverSyncedMs,
          openedAtMonotonicMs: clock.monotonicMs,
        );
        await wal.saveShiftSession(shift);
      }
      widget.coordinator
        ..activeShift = shift
        ..activeOperator = guestOperator
        ..terminalConfig = config;
    }

    if (widget.coordinator.activeSelfCheckoutSession == null &&
        widget.locator.isRegistered<SelfCheckoutSessionPort>()) {
      final terminalId = widget.coordinator.terminalConfig?.terminalId ?? 'KIOSK-SCO-01';
      final result = await widget.locator<SelfCheckoutSessionPort>().startSession(
        terminalId: terminalId,
      );
      if (result case Ok(:final value)) {
        widget.coordinator.activeSelfCheckoutSession = value;
      }
    }
    if (mounted) {
      setState(() {
        final cfg = widget.coordinator.terminalConfig;
        if (cfg != null) {
          _storeName = cfg.storeName;
          _registerLabel = cfg.registerLabel;
          _terminalId = cfg.terminalId;
        }
      });
    }
  }

  Future<void> _openAssistanceModal(BuildContext context) async {
    final sessionPort = widget.locator.isRegistered<SelfCheckoutSessionPort>()
        ? widget.locator<SelfCheckoutSessionPort>()
        : null;
    final session = widget.coordinator.activeSelfCheckoutSession;

    await PosModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => SelfCheckoutAssistanceModal(
        initialRequested: session?.assistanceRequested ?? false,
        onRequestHelp: (reason) {
          if (sessionPort != null && session != null) {
            unawaited(
              sessionPort.requestAssistance(sessionId: session.sessionId, reason: reason).then((r) {
                if (r case Ok(:final value)) {
                  widget.coordinator.activeSelfCheckoutSession = value;
                }
              }),
            );
          }
        },
        onAttendantUnlock: () {
          Navigator.of(dialogContext).pop();
          unawaited(_openStaffOverrideUnlock(context));
        },
        onCancel: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  Future<void> _openStaffOverrideUnlock(BuildContext context) async {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final operators = await wal.getActiveOperators();
    final lockoutBloc = PinLockoutBloc(
      dualClock: clock,
      walRepository: wal,
      terminalId: _terminalId,
      overrideSigningSecret: 'staging-override-secret',
    );
    final elevationBloc = SupervisorElevationBloc(
      operators: operators,
      allowedReasonCodes: const <StructuredReasonCode>[],
      lockoutBloc: lockoutBloc,
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
    );

    if (!context.mounted) {
      await elevationBloc.close();
      await lockoutBloc.close();
      return;
    }

    final authorized = await PosModalSheet.present<bool>(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
          BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
        ],
        child: SupervisorElevationModal(
          title: 'Attendant Assistance Needed',
          actionSummary: 'Enter a Supervisor PIN to unlock staff controls.',
          terminalId: _terminalId,
          onScanSupervisorOverrideQr: () {},
          onAuthorized: () => Navigator.of(dialogContext).pop(true),
        ),
      ),
    );

    await elevationBloc.close();
    await lockoutBloc.close();

    if ((authorized ?? false) && context.mounted) {
      final session = widget.coordinator.activeSelfCheckoutSession;
      if (session != null && widget.locator.isRegistered<SelfCheckoutSessionPort>()) {
        await widget.locator<SelfCheckoutSessionPort>().resolveAssistance(
          sessionId: session.sessionId,
          supervisorId: 'supervisor-override',
        );
      }
      widget.coordinator.clearSession();
      if (context.mounted) {
        context.go(Routes.boot);
      }
    }
  }

  Future<void> _openSessionMenu(BuildContext context) async {
    if (_isSessionMenuOpen) {
      return;
    }
    _isSessionMenuOpen = true;
    const anchorRect = Rect.fromLTWH(20, 28, 200, 48);
    final operator = widget.coordinator.activeOperator;
    final shift = widget.coordinator.activeShift;
    final clock = widget.locator<DualClock>();
    final openedMs = shift?.openedAtMonotonicMs ?? clock.monotonicMs;
    final uptime = _formatUptime(clock.monotonicMs - openedMs);

    try {
      await PosAnchoredPopover.present<void>(
        context: context,
        closeSemanticLabel: 'Close session menu',
        builder: (dialogContext) => CashierSessionPopover(
          anchorRect: anchorRect,
          operatorName: operator?.displayName ?? '-',
          operatorRole: operator?.role.name.toUpperCase() ?? '-',
          shiftLabel: '#${shift?.batchNumber ?? 1}',
          shiftStartedTimeLabel: 'Boot',
          uptimeLabel: uptime,
          openingFloatMinor: shift?.openingFloatMinor.minor ?? 1500000,
          exceptionCount: _exceptionCount,
          enableChaosEntry: widget.chaosEnabled && !widget.coordinator.isGuestSelfCheckout,
          onClose: () => Navigator.of(dialogContext).pop(),
          onExitGuestSelfCheckout: widget.coordinator.isGuestSelfCheckout
              ? () {
                  Navigator.of(dialogContext).pop();
                  unawaited(_exitGuestSelfCheckout(context));
                }
              : null,
          onLockTerminal: () {
            Navigator.of(dialogContext).pop();
            unawaited(_openTerminalLock(context));
          },
          onOpenDiagnostics: () {
            Navigator.of(dialogContext).pop();
            unawaited(_showTerminalHealthSheet(context, widget.locator, widget.coordinator));
          },
          onOpenSupervisorConsole: () {
            Navigator.of(dialogContext).pop();
            unawaited(_openSupervisorWithRbac(context));
          },
          onOpenChaosConsole: widget.chaosEnabled
              ? () {
                  Navigator.of(dialogContext).pop();
                  context.go(Routes.chaos);
                }
              : null,
        ),
      );
    } finally {
      _isSessionMenuOpen = false;
    }
  }

  Future<void> _exitGuestSelfCheckout(BuildContext context) async {
    final shift = widget.coordinator.activeShift;
    if (shift != null &&
        shift.id.startsWith('guest-shift-') &&
        shift.status != ShiftStatus.closed) {
      final wal = widget.locator<WalRepositoryPort>();
      final clock = widget.locator<DualClock>();
      await wal.saveShiftSession(
        shift.copyWith(status: ShiftStatus.closed, closedAtServerMs: clock.serverSyncedMs),
      );
    }
    widget.coordinator.clearSession();
    if (context.mounted) {
      context.go(Routes.boot);
    }
  }

  Future<void> _openTerminalLock(BuildContext context) async {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final operators = await wal.getActiveOperators();
    final shift =
        widget.coordinator.activeShift ??
        await wal.getActiveShift() ??
        ShiftSession(
          id: widget.coordinator.shiftId,
          terminalId: _terminalId,
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: widget.coordinator.operatorId,
          activeOperatorId: widget.coordinator.operatorId,
          openingFloatMinor: const Money(1500000),
          status: ShiftStatus.open,
          openedAtServerMs: clock.serverSyncedMs,
          openedAtMonotonicMs: clock.monotonicMs,
        );

    final lockoutBloc = PinLockoutBloc(
      dualClock: clock,
      walRepository: wal,
      terminalId: shift.terminalId,
      overrideSigningSecret: 'staging-override-secret',
    );
    final lockBloc = TerminalLockBloc(
      initialShift: shift,
      operators: operators,
      walRepository: wal,
      sessionContext: widget.coordinator.sessionContext,
      lockoutBloc: lockoutBloc,
      clock: clock,
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
    )..add(const TerminalLockShiftRequested());

    if (!context.mounted) {
      await lockBloc.close();
      await lockoutBloc.close();
      return;
    }

    await TerminalLockModal.show(
      context: context,
      lockBloc: lockBloc,
      lockoutBloc: lockoutBloc,
      activeOwnerName: widget.coordinator.activeOperator?.displayName ?? '-',
      terminalId: shift.terminalId,
      onScanSupervisorOverrideQr: () {},
      onUnlocked: () {
        widget.coordinator.activeShift = lockBloc.state.shift;
        Navigator.of(context, rootNavigator: true).pop();
      },
    );

    await lockBloc.close();
    await lockoutBloc.close();
  }

  Future<void> _openSupervisorWithRbac(BuildContext context) async {
    if (widget.coordinator.activeOperator?.role == OperatorRole.supervisor) {
      context.go(Routes.supervisor);
      return;
    }

    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final operators = await wal.getActiveOperators();
    final lockoutBloc = PinLockoutBloc(
      dualClock: clock,
      walRepository: wal,
      terminalId: _terminalId,
      overrideSigningSecret: 'staging-override-secret',
    );
    final elevationBloc = SupervisorElevationBloc(
      operators: operators,
      allowedReasonCodes: const <StructuredReasonCode>[],
      lockoutBloc: lockoutBloc,
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
    );

    if (!context.mounted) {
      await elevationBloc.close();
      await lockoutBloc.close();
      return;
    }

    final authorized = await PosModalSheet.present<bool>(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<SupervisorElevationBloc>.value(value: elevationBloc),
          BlocProvider<PinLockoutBloc>.value(value: lockoutBloc),
        ],
        child: SupervisorElevationModal(
          title: 'Supervisor Elevation Required',
          actionSummary: 'Enter a Supervisor PIN to access Supervisor Console & EOD.',
          terminalId: _terminalId,
          onScanSupervisorOverrideQr: () {},
          onAuthorized: () => Navigator.of(dialogContext).pop(true),
        ),
      ),
    );

    await elevationBloc.close();
    await lockoutBloc.close();

    if ((authorized ?? false) && context.mounted) {
      context.go(Routes.supervisor);
    }
  }

  Future<void> _printBookingCheckInReceipt(Booking booking) async {
    if (!widget.locator.isRegistered<ReceiptPrinterPort>()) {
      return;
    }
    final printer = widget.locator<ReceiptPrinterPort>();
    final config =
        widget.coordinator.terminalConfig ??
        (widget.locator.isRegistered<WalRepositoryPort>()
            ? await widget.locator<WalRepositoryPort>().getTerminalConfig()
            : null);
    final lineWidth = widget.locator.isRegistered<HardwareProfile>()
        ? widget.locator<HardwareProfile>().receiptWidthChars
        : null;
    final lines = ReceiptPrintFormatter.formatBookingCheckInLines(
      booking: booking,
      printCountBeforeIncrement: 0,
      terminalConfig: config,
      lineWidth: lineWidth,
    );
    await printer.printReceipt(
      ReceiptPrintRequest(
        orderId: booking.bookingCode,
        receiptNumber: '#${booking.bookingCode}',
        contentLines: lines,
        printCount: 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<CatalogBloc>.value(value: _catalogBloc),
        BlocProvider<CartBloc>(
          create: (_) => CartBloc(
            heldOrderDao: widget.locator<HeldOrderRepositoryPort>(),
            clock: widget.locator<DualClock>(),
            couponPort: widget.locator.isRegistered<CouponPort>()
                ? widget.locator<CouponPort>()
                : null,
            shiftId: widget.coordinator.shiftId,
            operatorId: widget.coordinator.operatorId,
          )..add(const CartStarted()),
        ),
        BlocProvider<CustomAmountKeypadBloc>(create: (_) => CustomAmountKeypadBloc()),
      ],
      child: Builder(
        builder: (innerContext) {
          final isGuest = widget.coordinator.isGuestSelfCheckout;
          final tenantCaps = widget.locator.isRegistered<ActiveTenantCapabilities>()
              ? widget.locator<ActiveTenantCapabilities>()
              : null;
          final nextOrderNumber = widget.coordinator.peekNextOrderId(
            clock: widget.locator<DualClock>(),
          );
          final capabilityContext = RegisterCapabilityContext(
            accessMode: widget.coordinator.accessMode,
            copy: innerContext.posCopy,
            cartGateway: BlocRegisterCartGateway(innerContext.read<CartBloc>()),
            isOnline: true,
            terminalId: widget.coordinator.terminalConfig?.terminalId ?? 'POS-TERM-01',
            orderNumber: nextOrderNumber,
            onBookingCheckInCompleted: (booking) => unawaited(_printBookingCheckInReceipt(booking)),
            onBookingProceedToPayment: (booking) {
              final cartBloc = innerContext.read<CartBloc>();
              if (cartBloc.state.activeBooking?.bookingCode == booking.bookingCode) {
                _openChoosePaymentModal(innerContext, cartBloc.state);
                return;
              }
              cartBloc.add(CartBookingApplied(booking));
              unawaited(
                cartBloc.stream
                    .firstWhere((state) => state.activeBooking?.bookingCode == booking.bookingCode)
                    .then((updatedCartState) {
                      if (!innerContext.mounted) {
                        return;
                      }
                      _openChoosePaymentModal(innerContext, updatedCartState);
                    }),
              );
            },
            onOrderHeld: () {
              widget.coordinator.orderCounter += 1;
            },
          );
          RegisterSearchActionCapability? activeSearchAction;
          for (final action
              in tenantCaps?.searchActions ?? const <RegisterSearchActionCapability>[]) {
            if (action.isVisible(capabilityContext)) {
              activeSearchAction = action;
              break;
            }
          }
          final headerActions = <Widget>[
            for (final action
                in tenantCaps?.headerActions ?? const <RegisterHeaderActionCapability>[])
              if (action.isVisible(capabilityContext))
                PosSecondaryButton(
                  key: action.buttonKey,
                  label: action.label(capabilityContext),
                  leadingIcon: action.icon,
                  onPressed: () => action.onTrigger(innerContext, capabilityContext),
                ),
          ];
          final workspaceTabs = <RegisterWorkspaceTabItem>[
            for (final tab in tenantCaps?.workspaceTabs ?? const <RegisterWorkspaceTabCapability>[])
              if (tab.isVisible(capabilityContext))
                RegisterWorkspaceTabItem(
                  id: tab.id,
                  label: tab.label(capabilityContext),
                  child: tab.buildWorkspace(innerContext, capabilityContext),
                ),
          ];
          final cartHeaderActions = <Widget>[
            for (final action
                in tenantCaps?.cartHeaderActions ?? const <CartHeaderActionCapability>[])
              if (action.isVisible(capabilityContext))
                action.buildTrigger(innerContext, capabilityContext),
          ];
          final cartAddons = <Widget>[
            for (final addon in tenantCaps?.cartAddons ?? const <CartAddonCapability>[])
              if (addon.isVisible(capabilityContext))
                addon.buildAddon(innerContext, capabilityContext),
          ];
          final cartFooterActions = <Widget>[
            for (final action
                in tenantCaps?.cartFooterActions ?? const <CartFooterActionCapability>[])
              if (action.isVisible(capabilityContext))
                action.buildAction(innerContext, capabilityContext),
          ];
          return RegisterScreen(
            accessMode: widget.coordinator.accessMode,
            storeName: _storeName,
            registerLabel: isGuest ? 'Self-Checkout' : _registerLabel,
            cashierShortName: isGuest
                ? 'Guest'
                : (widget.coordinator.activeOperator?.shortName ?? '-'),
            orderNumber: nextOrderNumber,
            exceptionCount: _exceptionCount,
            offlineQueuedCount: _offlineCount,
            headerActionWidgets: headerActions,
            extraWorkspaceTabs: workspaceTabs,
            cartHeaderActionWidgets: cartHeaderActions,
            cartAddonWidgets: cartAddons,
            cartFooterActionWidgets: cartFooterActions,
            allowSplitPayment: tenantCaps?.allowSplitPayment,
            onRequestAssistance: () => unawaited(_openAssistanceModal(innerContext)),
            onStaffLogin: () => unawaited(_openStaffOverrideUnlock(innerContext)),
            onSessionTap: () => unawaited(_openSessionMenu(innerContext)),
            onTitleTap: widget.chaosEnabled && !isGuest
                ? () => innerContext.go(Routes.chaos)
                : null,
            onExceptionTap: () => unawaited(_openSupervisorWithRbac(innerContext)),
            onOfflineQueueTap: () => unawaited(
              PosModalSheet.present<void>(
                context: innerContext,
                builder: (dialogContext) => OfflineQueueModal(
                  queuedCount: _offlineCount,
                  aggregateExposureMinor: 0,
                  declinedCount: 0,
                  isOnline: true,
                  onSyncNow: () => Navigator.of(dialogContext).pop(),
                  onClose: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ),
            onSystemStatusTap: () => unawaited(
              _showTerminalHealthSheet(innerContext, widget.locator, widget.coordinator),
            ),
            onEdcStatusTap: () => unawaited(
              _showTerminalHealthSheet(innerContext, widget.locator, widget.coordinator),
            ),
            onPrinterStatusTap: () => unawaited(
              _showTerminalHealthSheet(innerContext, widget.locator, widget.coordinator),
            ),
            onScanBarcode: activeSearchAction != null
                ? () => activeSearchAction!.onTrigger(innerContext, capabilityContext)
                : null,
            onTaxInfoPressed: () => unawaited(
              CalculationDetailsPopover.show(
                context: innerContext,
                anchorRect: Rect.fromLTWH(size.width - 340, size.height - 220, 40, 40),
                cartBloc: innerContext.read<CartBloc>(),
              ),
            ),
            onSplitPayment: () {
              final cartState = innerContext.read<CartBloc>().state;
              widget.coordinator.setPendingCart(cartState, TenderType.edcCard, isSplit: true);
              innerContext.go(Routes.payment);
            },
            onCharge: () {
              final cartState = innerContext.read<CartBloc>().state;
              _openChoosePaymentModal(innerContext, cartState);
            },
          );
        },
      ),
    );
  }

  void _openChoosePaymentModal(BuildContext innerContext, CartState cartState) {
    final totalMinor = cartState.pricing.totalMinor.minor;
    final tenantCaps = widget.locator.isRegistered<ActiveTenantCapabilities>()
        ? widget.locator<ActiveTenantCapabilities>()
        : null;
    final basePolicy = PaymentMethodPolicy.fromAccessMode(widget.coordinator.accessMode);
    final effectivePolicy = tenantCaps == null
        ? basePolicy
        : PaymentMethodPolicy(
            allowCash: basePolicy.allowCash,
            allowSplitPayment: basePolicy.allowSplitPayment && tenantCaps.allowSplitPayment,
            showOrderNumberCaption: basePolicy.showOrderNumberCaption,
            modalTitle: basePolicy.modalTitle,
            edcCardTitle: basePolicy.edcCardTitle,
            qrisTitle: basePolicy.qrisTitle,
          );
    unawaited(
      ChoosePaymentMethodModal.show(
        context: innerContext,
        orderNumber: widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>()),
        totalDueMinor: totalMinor,
        cashRoundingDeltaMinor: CashRoundingCalculator.roundingDeltaMinor(totalMinor),
        dualClock: widget.locator<DualClock>(),
        policy: effectivePolicy,
        paymentRails: tenantCaps?.enabledPaymentRails,
        accessMode: widget.coordinator.accessMode,
        onTenderSelected: (tender) {
          Navigator.of(innerContext).pop();
          widget.coordinator.setPendingCart(cartState, tender);
          innerContext.go(Routes.payment);
        },
        onOpenSplitPayment: () {
          Navigator.of(innerContext).pop();
          widget.coordinator.setPendingCart(cartState, TenderType.edcCard, isSplit: true);
          innerContext.go(Routes.payment);
        },
      ),
    );
  }
}

class PaymentRouteHost extends StatefulWidget {
  const PaymentRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<PaymentRouteHost> createState() => _PaymentRouteHostState();
}

class _PaymentRouteHostState extends State<PaymentRouteHost> {
  String? _lockedSplitOrderId;
  bool _isSplitEdcConnected = true;
  bool _hasCommittedSettlement = false;

  @override
  void initState() {
    super.initState();
    if (widget.coordinator.isSplitCheckout) {
      unawaited(_probeSplitEdcConnection());
    }
  }

  Future<void> _probeSplitEdcConnection() async {
    final connected = await widget.locator<EdcDriverPort>().checkConnection();
    if (!mounted) {
      return;
    }
    setState(() {
      _isSplitEdcConnected = connected;
    });
  }

  void _confirmActiveBookingCheckIn(String? bookingCode, String? orderId) {
    if (bookingCode == null || !widget.locator.isRegistered<BookingPort>()) {
      return;
    }
    unawaited(
      widget.locator<BookingPort>().confirmCheckIn(bookingCode: bookingCode, orderId: orderId),
    );
  }

  Future<void> _commitQrisSettlement(QrisPaymentExecutionState state) async {
    if (_hasCommittedSettlement) {
      return;
    }
    final settlement = state.settlementResult;
    if (settlement == null) {
      return;
    }
    _hasCommittedSettlement = true;
    final activeBookingCode = widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
    final railLabel = switch (widget.coordinator.selectedTender) {
      TenderType.virtualAccount => 'Virtual Account',
      _ => 'QRIS',
    };
    await widget.coordinator.recordAndPersistPayment(
      walRepository: widget.locator<WalRepositoryPort>(),
      clock: widget.locator<DualClock>(),
      amountMinor: state.amountMinor,
      railLabel: railLabel,
      tenderType: widget.coordinator.selectedTender,
      idempotencyKey: state.idempotencyKey,
      gatewayIntentId: settlement.gatewayIntentId ?? state.gatewayIntentId,
      approvalCode: settlement.approvalCode,
      rrn: settlement.rrn,
      maskedPan: settlement.maskedPan,
    );
    _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
    if (mounted) {
      context.go(Routes.receipt);
    }
  }

  Future<void> _commitEdcSettlement(EdcPaymentExecutionState state) async {
    if (_hasCommittedSettlement) {
      return;
    }
    final approved = state.approvedFrame;
    if (approved == null) {
      return;
    }
    _hasCommittedSettlement = true;
    final activeBookingCode = widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
    await widget.coordinator.recordAndPersistPayment(
      walRepository: widget.locator<WalRepositoryPort>(),
      clock: widget.locator<DualClock>(),
      amountMinor: state.amountMinor,
      railLabel: 'EDC Card',
      tenderType: TenderType.edcCard,
      idempotencyKey: state.idempotencyKey,
      approvalCode: approved.approvalCode,
      rrn: approved.stan,
      maskedPan: approved.maskedPan,
      cardTokenHash: approved.cardTokenHash,
    );
    _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
    if (mounted) {
      context.go(Routes.receipt);
    }
  }

  void _completeSplitSaga(CheckoutSagaState state) {
    if (_hasCommittedSettlement) {
      return;
    }
    final order = state.order;
    if (order == null) {
      return;
    }
    _hasCommittedSettlement = true;
    final activeBookingCode = widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
    widget.coordinator.recordCompletedSaga(
      order: order,
      legs: state.legs,
      railLabel: 'Split Tender',
    );
    _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
    if (mounted) {
      context.go(Routes.receipt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wal = widget.locator<WalRepositoryPort>();
    final clock = widget.locator<DualClock>();
    final pricing = widget.coordinator.pendingCartState?.pricing;
    final grossMinusTax = pricing == null
        ? 0
        : (pricing.preRoundingTotalMinor.minor - pricing.taxMinor.minor);
    final taxMinor = pricing?.taxMinor.minor ?? 0;
    final totalMinor = pricing?.totalMinor.minor ?? 0;

    if (widget.coordinator.isSplitCheckout) {
      final lockedOrderId = _lockedSplitOrderId;
      if (lockedOrderId != null) {
        return _buildSplitSagaExecution(lockedOrderId: lockedOrderId, wal: wal, clock: clock);
      }
      return _buildSplitStaging(wal: wal, clock: clock);
    }

    final body = switch (widget.coordinator.selectedTender) {
      TenderType.cash => CashTenderCalculatorScreen(
        grossSalesMinor: grossMinusTax,
        taxMinor: taxMinor,
        onBack: () => context.go(Routes.register),
        onCompleteCashPayment:
            ({
              required int tenderedMinor,
              required int changeDueMinor,
              required CashSettlementJournal journal,
            }) async {
              final activeBookingCode =
                  widget.coordinator.pendingCartState?.activeBooking?.bookingCode;
              await widget.coordinator.recordAndPersistPayment(
                walRepository: wal,
                clock: clock,
                amountMinor: journal.cashDebitMinor,
                railLabel: 'Cash',
                tenderType: TenderType.cash,
              );
              _confirmActiveBookingCheckIn(activeBookingCode, widget.coordinator.lastOrderId);
              if (widget.locator.isRegistered<ReceiptPrinterPort>()) {
                unawaited(
                  widget.locator<ReceiptPrinterPort>().openCashDrawer().catchError((Object _) {}),
                );
              }
              if (context.mounted) {
                context.go(Routes.receipt);
              }
            },
      ),
      TenderType.qris ||
      TenderType.virtualAccount => _buildQrisExecution(totalMinor: totalMinor, clock: clock),
      TenderType.edcCard => _buildEdcExecution(totalMinor: totalMinor, clock: clock),
    };

    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(child: body),
    );
  }

  Widget _buildSplitStaging({required WalRepositoryPort wal, required DualClock clock}) {
    final pending = widget.coordinator.pendingCartState;
    final cartSnapshot = pending == null
        ? const CheckoutCartSnapshot()
        : CheckoutCartSnapshot(
            items: pending.items
                .map(
                  (item) => CheckoutCartLine(
                    id: item.id,
                    sku: item.sku,
                    name: item.name,
                    unitPriceMinor: Money(item.unitPriceMinor),
                    quantity: item.quantity,
                    catalogItemId: item.catalogItemId,
                    customNote: item.customNote,
                  ),
                )
                .toList(growable: false),
            discountMode: pending.discountMode,
            pricing: pending.pricing,
            mdrBasisPoints: pending.mdrBasisPoints,
          );
    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: BlocProvider<CheckoutStagingBloc>(
          create: (_) =>
              CheckoutStagingBloc(
                connectivityPort: widget.locator<ConnectivityPort>(),
                walRepository: wal,
                clock: clock,
              )..add(
                CheckoutStagingStarted(
                  cartSnapshot: cartSnapshot,
                  shiftId: widget.coordinator.shiftId,
                  operatorId: widget.coordinator.operatorId,
                  isEdcConnected: _isSplitEdcConnected,
                ),
              ),
          child: Center(
            child: SplitTenderOrchestratorModal(
              onClose: () => context.go(Routes.register),
              onLockedOrder: (orderId) {
                if (!mounted) {
                  return;
                }
                setState(() {
                  _lockedSplitOrderId = orderId;
                });
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplitSagaExecution({
    required String lockedOrderId,
    required WalRepositoryPort wal,
    required DualClock clock,
  }) {
    return Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: BlocProvider<CheckoutSagaBloc>(
          create: (_) => CheckoutSagaBloc(
            walRepository: wal,
            paymentGateway: widget.locator<PaymentGatewayPort>(),
            edcDriver: widget.locator<EdcDriverPort>(),
            dualClock: clock,
          )..add(CheckoutSagaLoaded(orderId: lockedOrderId)),
          child: BlocConsumer<CheckoutSagaBloc, CheckoutSagaState>(
            listener: (context, state) {
              if (state.status == CheckoutSagaStatus.ready) {
                context.read<CheckoutSagaBloc>().add(const CheckoutSagaStarted());
              } else if (state.status == CheckoutSagaStatus.completed) {
                _completeSplitSaga(state);
              }
            },
            builder: (context, state) {
              final isFailed = state.status == CheckoutSagaStatus.failed;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: PosSurfaceCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Text('Executing Split Payment', style: PosTypography.titleMd),
                        const SizedBox(height: Spacing.md),
                        if (state.legs.isNotEmpty)
                          SagaStepper(legs: state.legs, activeLegIndex: state.activeLegIndex),
                        const SizedBox(height: Spacing.md),
                        if (!isFailed)
                          const Center(
                            child: PosAnimatedIcon(
                              LucideIcons.loaderCircle,
                              size: PosIconSize.xxl,
                              color: PosColors.primary,
                              loop: true,
                            ),
                          )
                        else ...<Widget>[
                          PosCalloutBanner(
                            key: const ValueKey<String>('split-saga-error-banner'),
                            tone: CalloutTone.warning,
                            title: 'Split Payment Leg Failed',
                            message: state.errorMessage ?? 'Payment adapter reported a failure.',
                            isLiveRegion: true,
                          ),
                          const SizedBox(height: Spacing.md),
                          PosPrimaryButton(
                            key: const ValueKey<String>('split-saga-retry-btn'),
                            label: 'Retry Split Execution',
                            onPressed: () =>
                                context.read<CheckoutSagaBloc>().add(const CheckoutSagaStarted()),
                          ),
                          const SizedBox(height: Spacing.sm),
                          PosSecondaryButton(
                            key: const ValueKey<String>('split-saga-cancel-btn'),
                            label: 'Back to Register',
                            onPressed: () => context.go(Routes.register),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildQrisExecution({required int totalMinor, required DualClock clock}) {
    final nextOrderId = widget.coordinator.peekNextOrderId();
    return BlocProvider<QrisPaymentExecutionBloc>(
      create: (_) => QrisPaymentExecutionBloc(
        paymentGateway: widget.locator<PaymentGatewayPort>(),
        clock: clock,
        orderId: nextOrderId,
        paymentLegId: 'leg-$nextOrderId-1',
        tenderType: widget.coordinator.selectedTender,
        amountMinor: totalMinor,
      )..add(const QrisPaymentExecutionAuthorizationStarted()),
      child: BlocConsumer<QrisPaymentExecutionBloc, QrisPaymentExecutionState>(
        listenWhen: (previous, current) => !previous.isSettled && current.isSettled,
        listener: (context, state) => unawaited(_commitQrisSettlement(state)),
        builder: (context, state) {
          final bloc = context.read<QrisPaymentExecutionBloc>();
          return DynamicQrisExecutionScreen(
            tenderType: widget.coordinator.selectedTender,
            amountMinor: state.amountMinor,
            remainingTtlMs: state.remainingTtlMs,
            canCheckStatus: state.canCheckStatus,
            qrPayload: state.qrPayload,
            vaNumber: state.vaNumber,
            vaBank: state.vaBank,
            gatewayIntentId: state.gatewayIntentId,
            isAuthorizing: state.isAuthorizing,
            errorMessage: state.errorMessage,
            onCheckStatus: () =>
                bloc.add(const QrisPaymentExecutionStatusCheckRequested(isManual: true)),
            onGenerateNewQr: () => bloc.add(const QrisPaymentExecutionAuthorizationStarted()),
            onCancel: () => context.go(Routes.register),
          );
        },
      ),
    );
  }

  Widget _buildEdcExecution({required int totalMinor, required DualClock clock}) {
    return BlocProvider<EdcPaymentExecutionBloc>(
      create: (_) => EdcPaymentExecutionBloc(
        edcDriver: widget.locator<EdcDriverPort>(),
        clock: clock,
        amountMinor: totalMinor,
      )..add(const EdcPaymentExecutionSaleStarted()),
      child: BlocConsumer<EdcPaymentExecutionBloc, EdcPaymentExecutionState>(
        listenWhen: (previous, current) => !previous.isApproved && current.isApproved,
        listener: (context, state) => unawaited(_commitEdcSettlement(state)),
        builder: (context, state) {
          final bloc = context.read<EdcPaymentExecutionBloc>();
          return EdcCardExecutionScreen(
            amountMinor: state.amountMinor,
            phase: state.phase,
            idempotencyKey: state.idempotencyKey,
            isVelocityLocked: state.isVelocityLocked,
            terminalErrorMessage: state.terminalErrorMessage,
            onRetryWithIdempotencyKey: (key) =>
                bloc.add(EdcPaymentExecutionSaleStarted(reuseIdempotencyKey: key)),
            onCancel: () {
              bloc.add(const EdcPaymentExecutionSaleCancelled());
              if (context.mounted) {
                context.go(Routes.register);
              }
            },
          );
        },
      ),
    );
  }
}

class ReceiptRouteHost extends StatefulWidget {
  const ReceiptRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<ReceiptRouteHost> createState() => _ReceiptRouteHostState();
}

class _ReceiptRouteHostState extends State<ReceiptRouteHost> {
  late final ReceiptHostBloc _receiptBloc;

  @override
  void initState() {
    super.initState();
    _receiptBloc = ReceiptHostBloc();
    unawaited(_printReceipt(silentOnError: true));
  }

  @override
  void dispose() {
    unawaited(_receiptBloc.close());
    super.dispose();
  }

  Future<void> _printReceipt({bool silentOnError = false}) async {
    final printer = widget.locator<ReceiptPrinterPort>();
    final config =
        widget.coordinator.terminalConfig ??
        await widget.locator<WalRepositoryPort>().getTerminalConfig();
    final orderId =
        widget.coordinator.lastOrderId ??
        widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>());
    final totalMinor = widget.coordinator.lastPaidAmountMinor ?? 0;
    final railLabel = widget.coordinator.lastRailLabel ?? 'Cash';
    final lineWidth = widget.locator.isRegistered<HardwareProfile>()
        ? widget.locator<HardwareProfile>().receiptWidthChars
        : null;
    final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
      orderId: orderId,
      totalMinor: totalMinor,
      railLabel: railLabel,
      printCountBeforeIncrement: _receiptBloc.state.printCount,
      terminalConfig: config,
      order: widget.coordinator.lastOrder,
      items: widget.coordinator.lastOrderItems,
      booking: widget.coordinator.lastBooking,
      maskedPan: widget.coordinator.lastMaskedPan,
      approvalCode: widget.coordinator.lastApprovalCode,
      depositPaidMinor: widget.coordinator.lastDepositPaidMinor,
      lineWidth: lineWidth,
    );
    final status = await printer.printReceipt(
      ReceiptPrintRequest(
        orderId: orderId,
        receiptNumber: '#$orderId',
        contentLines: lines,
        printCount: _receiptBloc.state.printCount,
      ),
    );
    if (!mounted || _receiptBloc.isClosed) {
      return;
    }
    if (status == PrinterStatus.paperOk) {
      _receiptBloc.add(const ReceiptPrintSucceeded());
      return;
    }
    _receiptBloc.add(ReceiptPrintFaulted(status));
    if (!silentOnError) {
      PosToast.show(context, message: 'Printer fault: ${status.name}', tone: PosToastTone.warning);
    }
  }

  Future<void> _sendDigitalReceipt(String channelLabel) async {
    final channel = DigitalReceiptChannel.fromLabel(channelLabel);
    if (channel == null || !widget.locator.isRegistered<DigitalReceiptPort>()) {
      return;
    }
    final orderId =
        widget.coordinator.lastOrderId ??
        widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>());
    final totalMinor = widget.coordinator.lastPaidAmountMinor ?? 0;
    final railLabel = widget.coordinator.lastRailLabel ?? 'Cash';
    final port = widget.locator<DigitalReceiptPort>();

    final sent = await PosModalSheet.show<DigitalReceiptSent>(
      context: context,
      title: 'Send via ${channel.label}',
      maxWidth: 440,
      child: _DigitalReceiptModalContent(
        channel: channel,
        orderId: orderId,
        amountMinor: totalMinor,
        railLabel: railLabel,
        port: port,
      ),
    );
    if (sent == null || !mounted) {
      return;
    }
    PosToast.show(
      context,
      message: 'Receipt sent to ${sent.destination} via ${sent.channel.label}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReceiptHostBloc>.value(
      value: _receiptBloc,
      child: BlocBuilder<ReceiptHostBloc, ReceiptHostState>(
        builder: (context, state) {
          return Scaffold(
            backgroundColor: PosColors.surface,
            body: SafeArea(
              child: ReceiptConfirmedScreen(
                orderId:
                    widget.coordinator.lastOrderId ??
                    widget.coordinator.peekNextOrderId(clock: widget.locator<DualClock>()),
                amountMinor: widget.coordinator.lastPaidAmountMinor ?? 0,
                railLabel: widget.coordinator.lastRailLabel ?? 'Cash',
                printCount: state.printCount,
                isSelfCheckout: widget.coordinator.accessMode.isSelfCheckout,
                onPrintReceipt: () => unawaited(_printReceipt()),
                onSendDigitalReceipt: widget.locator.isRegistered<DigitalReceiptPort>()
                    ? (channel) => unawaited(_sendDigitalReceipt(channel))
                    : null,
                onStartNewSale: () {
                  final session = widget.coordinator.activeSelfCheckoutSession;
                  if (widget.coordinator.accessMode.isSelfCheckout &&
                      session != null &&
                      widget.locator.isRegistered<SelfCheckoutSessionPort>()) {
                    unawaited(
                      widget.locator<SelfCheckoutSessionPort>().completeSession(
                        sessionId: session.sessionId,
                        orderId: widget.coordinator.lastOrderId,
                      ),
                    );
                    widget.coordinator.activeSelfCheckoutSession = null;
                  }
                  context.go(Routes.register);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class SupervisorRouteHost extends StatefulWidget {
  const SupervisorRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<SupervisorRouteHost> createState() => _SupervisorRouteHostState();
}

class _SupervisorRouteHostState extends State<SupervisorRouteHost> {
  late final SupervisorConsoleBloc _supervisorBloc;

  @override
  void initState() {
    super.initState();
    _supervisorBloc = SupervisorConsoleBloc(walRepository: widget.locator<WalRepositoryPort>())
      ..add(const SupervisorConsoleExceptionsLoadRequested());
  }

  @override
  void dispose() {
    unawaited(_supervisorBloc.close());
    super.dispose();
  }

  Future<void> _openTransactionDetail(TransactionHistoryEntry entry) async {
    final wal = widget.locator<WalRepositoryPort>();
    final ledgerEntries = await wal.getLedgerEntriesForOrder(entry.orderId);
    if (!mounted) {
      return;
    }

    final ledgerLines = ledgerEntries
        .map((LedgerEntry line) {
          final parts = line.accountCode.code.split('-');
          final code = parts.first;
          final name = parts.length > 1 ? parts.sublist(1).join(' ') : line.accountCode.code;
          return CoaLedgerLine(
            accountCode: code,
            accountName: name,
            debitMinor: line.debitMinor.minor,
            creditMinor: line.creditMinor.minor,
          );
        })
        .toList(growable: false);

    final operatorId = widget.coordinator.operatorId;
    final operatorName = widget.coordinator.activeOperator?.shortName;
    final terminalId = widget.coordinator.terminalConfig?.terminalId ?? '-';
    final isVoided = entry.statusLabel == 'Voided';
    final refundedMinor = isVoided ? entry.amountMinor : 0;
    final availableMinor = entry.amountMinor - refundedMinor;

    await PosSlideOverDrawer.show<void>(
      context: context,
      title: 'Transaction Details',
      child: TransactionDetailDrawer(
        orderId: entry.orderId,
        statusLabel: entry.statusLabel,
        operatorId: operatorId,
        operatorName: operatorName,
        timestampLabel: entry.timestampLabel,
        railLabel: entry.railLabel,
        maskedPan: entry.maskedPan,
        rrn: entry.rrn,
        authCode: entry.authCode,
        tid: terminalId,
        originalMinor: entry.amountMinor,
        refundedMinor: refundedMinor,
        availableMinor: availableMinor,
        batchOpen: widget.coordinator.activeShift?.batchStatus != BatchStatus.settled,
        ledgerLines: ledgerLines,
        isEmbeddedInDrawer: true,
        onTriggerReversal: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final batchNum = widget.coordinator.activeShift?.batchNumber ?? 1;
    final openingFloat = widget.coordinator.activeShift?.openingFloatMinor.minor ?? 1500000;
    final salesMinor = widget.coordinator.totalSalesMinor;

    return BlocProvider<SupervisorConsoleBloc>.value(
      value: _supervisorBloc,
      child: BlocBuilder<SupervisorConsoleBloc, SupervisorConsoleState>(
        builder: (context, state) {
          final tabContent = switch (state.activeTab) {
            SupervisorTab.exceptions => OperationalExceptionDesk(
              items: state.exceptions,
              onRequestSupervisorAction: (_) {},
            ),
            SupervisorTab.historyReversals => TransactionHistoryView(
              entries: widget.coordinator.recordedHistory,
              searchQuery: state.historyQuery,
              selectedStatus: state.historyStatus,
              onSearchChanged: (value) =>
                  _supervisorBloc.add(SupervisorConsoleHistoryQueryChanged(value)),
              onStatusSelected: (value) =>
                  _supervisorBloc.add(SupervisorConsoleHistoryStatusSelected(value)),
              onSelectEntry: (entry) => unawaited(_openTransactionDetail(entry)),
              onOpenReceiptQrScan: () {},
            ),
            SupervisorTab.endOfDay => EndOfDayReconciliationView(
              batchNumber: batchNum,
              localWalTotalMinor: salesMinor,
              edcBatchTotalMinor: salesMinor,
              acquirerTotalMinor: salesMinor,
              netVarianceMinor: 0,
              missingRrns: const <String>[],
              expectedCashMinor: openingFloat,
              countedCashMinor: openingFloat,
              canSettleBatch: state.exceptions.isEmpty,
              onSettleBatch: () async {
                final wal = widget.locator<WalRepositoryPort>();
                final clock = widget.locator<DualClock>();
                final activeShift = widget.coordinator.activeShift ?? await wal.getActiveShift();
                if (activeShift != null) {
                  await wal.saveShiftSession(
                    activeShift.copyWith(
                      status: ShiftStatus.closed,
                      batchStatus: BatchStatus.settled,
                      closedAtServerMs: clock.serverSyncedMs,
                    ),
                  );
                }
                await wal.saveEodReconciliation(
                  EodReconciliation(
                    id: 'eod-$batchNum-${clock.monotonicMs}',
                    shiftId: widget.coordinator.shiftId,
                    batchNumber: batchNum,
                    cardWalTotalMinor: Money(salesMinor),
                    cardEdcTotalMinor: Money(salesMinor),
                    cardAcquirerTotalMinor: Money(salesMinor),
                    cardVarianceMinor: Money.zero,
                    qrisWalletWalTotalMinor: Money.zero,
                    qrisWalletAcquirerTotalMinor: Money.zero,
                    qrisWalletVarianceMinor: Money.zero,
                    expectedCashMinor: Money(openingFloat),
                    countedCashMinor: Money(openingFloat),
                    cashVarianceMinor: Money.zero,
                    auditPackHash: 'audit-$batchNum-${clock.monotonicMs}',
                    closedAtServerMs: clock.serverSyncedMs,
                  ),
                );
                widget.coordinator.activeShift = null;
                widget.coordinator.activeOperator = null;
                widget.coordinator.totalSalesMinor = 0;
                widget.coordinator.nextBatchNumber = batchNum + 1;
                widget.coordinator.recordedHistory.clear();
                if (context.mounted) {
                  context.go(Routes.boot);
                }
              },
            ),
          };

          return Scaffold(
            backgroundColor: PosColors.surface,
            body: SafeArea(
              child: SupervisorConsoleShell(
                batchNumber: batchNum,
                batchSettled: false,
                openExceptionCount: state.exceptions.length,
                activeTab: state.activeTab,
                onSelectTab: (tab) => _supervisorBloc.add(SupervisorConsoleTabSelected(tab)),
                onBackToRegister: () => context.go(Routes.register),
                tabContent: tabContent,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DigitalReceiptModalContent extends StatefulWidget {
  const _DigitalReceiptModalContent({
    required this.channel,
    required this.orderId,
    required this.amountMinor,
    required this.railLabel,
    required this.port,
  });

  final DigitalReceiptChannel channel;
  final String orderId;
  final int amountMinor;
  final String railLabel;
  final DigitalReceiptPort port;

  @override
  State<_DigitalReceiptModalContent> createState() => _DigitalReceiptModalContentState();
}

class _DigitalReceiptModalContentState extends State<_DigitalReceiptModalContent> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isSending = false;
  String? _errorMessage;

  bool get _isPhoneChannel =>
      widget.channel == DigitalReceiptChannel.whatsapp ||
      widget.channel == DigitalReceiptChannel.sms;

  @override
  void initState() {
    super.initState();
    if (!_isPhoneChannel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _appendKey(String key) {
    final current = _controller.text;
    if (key == '+' && current.isNotEmpty) {
      return;
    }
    if (current.length >= 16) {
      return;
    }
    final next = '$current$key';
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  void _backspace() {
    final current = _controller.text;
    if (current.isEmpty) {
      return;
    }
    final next = current.substring(0, current.length - 1);
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _submit() async {
    if (_isSending) {
      return;
    }
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    final result = await widget.port.sendReceipt(
      orderId: widget.orderId,
      amountMinor: Money(widget.amountMinor),
      channel: widget.channel,
      destination: _controller.text,
      railLabel: widget.railLabel,
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        Navigator.of(context).pop(value);
      case Err(:final error):
        setState(() {
          _isSending = false;
          _errorMessage = error.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardType = switch (widget.channel) {
      DigitalReceiptChannel.email => TextInputType.emailAddress,
      DigitalReceiptChannel.whatsapp || DigitalReceiptChannel.sms => TextInputType.none,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PosTextField(
          key: const ValueKey<String>('digital-receipt-destination-input'),
          controller: _controller,
          focusNode: _focusNode,
          labelText: widget.channel.recipientLabel,
          hintText: widget.channel.recipientHint,
          keyboardType: keyboardType,
          readOnly: _isPhoneChannel,
          autofocus: !_isPhoneChannel,
          showCursor: true,
          enabled: !_isSending,
          textInputAction: TextInputAction.send,
          errorText: _errorMessage,
          onSubmitted: (_) => unawaited(_submit()),
        ),
        if (_isPhoneChannel) ...<Widget>[
          const SizedBox(height: Spacing.md),
          PosNumericKeypad(
            mode: KeypadMode.phoneGrid,
            spacing: Spacing.sm,
            enabled: !_isSending,
            onDigitPressed: _appendKey,
            onBackspace: _backspace,
          ),
        ],
        const SizedBox(height: Spacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PosSecondaryButton(
                label: 'Cancel',
                onPressed: _isSending ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: PosPrimaryButton(
                key: const ValueKey<String>('digital-receipt-send-btn'),
                label: _isSending ? 'Sending...' : 'Send Receipt',
                isEnabled: !_isSending,
                onPressed: _isSending ? null : () => unawaited(_submit()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
