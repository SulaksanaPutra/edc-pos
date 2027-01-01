import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/end_of_day_tab_host.dart';
import 'package:pos/core/routing/hosts/order_reversal_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:pos/features/supervisor_console/application/shift_sales_loader.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/operational_exception_desk.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_detail_drawer.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_history_view.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class SupervisorRouteHost extends StatefulWidget {
  const SupervisorRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<SupervisorRouteHost> createState() => _SupervisorRouteHostState();
}

class _SupervisorRouteHostState extends State<SupervisorRouteHost> {
  late final SupervisorConsoleBloc _supervisorBloc;
  bool _isReversing = false;

  @override
  void initState() {
    super.initState();
    _supervisorBloc = SupervisorConsoleBloc(
      walRepository: widget.locator<WalRepositoryPort>(),
      reversals: widget.locator<OrderReversalPort>(),
    )..add(const SupervisorConsoleExceptionsLoadRequested());
  }

  @override
  void dispose() {
    widget.coordinator.revokeSupervisorAccess();
    unawaited(_supervisorBloc.close());
    super.dispose();
  }

  Future<void> _openTransactionDetail(TransactionHistoryEntry entry) async {
    final wal = widget.locator<WalRepositoryPort>();
    final order = await wal.getOrderById(entry.orderId);
    final shift = await widget.locator<OrderReversalPort>().getShiftOfOrder(entry.orderId);
    final plan = await createOrderReversalPlanner(widget.locator).plan(entry.orderId);
    final operators = await wal.getActiveOperators();
    final ledgerEntries = await wal.getLedgerEntriesForOrder(entry.orderId);
    if (!mounted || order == null) {
      return;
    }

    final ledgerLines = ledgerEntries
        .map((LedgerEntry line) {
          final parts = line.accountCode.wireValue.split('-');
          final code = parts.first;
          final name = parts.length > 1 ? parts.sublist(1).join(' ') : line.accountCode.wireValue;
          return CoaLedgerLine(
            accountCode: code,
            accountName: name,
            debitMinor: line.debitMinor.minor,
            creditMinor: line.creditMinor.minor,
          );
        })
        .toList(growable: false);

    final operatorName = operators
        .where((operator) => operator.id == order.operatorId)
        .firstOrNull
        ?.shortName;
    final availableMinor = order.refundableRemainingMinor.minor;
    final refundedMinor =
        order.totalMinor.minor + (order.depositPaidMinor?.minor ?? 0) - availableMinor;

    await PosSlideOverDrawer.show<void>(
      context: context,
      title: context.strings.supervisor.transactionDetails,
      child: TransactionDetailDrawer(
        orderId: entry.orderId,
        status: entry.status,
        operatorId: order.operatorId,
        operatorName: operatorName,
        timestampLabel: DateTimeFormatter.formatServerTimestamp(
          order.createdAtServerMs,
          language: widget.coordinator.language,
        ),
        paymentMethod: entry.paymentMethod,
        maskedPan: entry.maskedPan,
        rrn: entry.rrn,
        authCode: entry.authCode,
        tid: shift?.terminalId ?? '-',
        originalMinor: entry.amountMinor,
        refundedMinor: refundedMinor,
        availableMinor: availableMinor,
        batchOpen: shift?.batchStatus != BatchStatus.settled,
        ledgerLines: ledgerLines,
        isEmbeddedInDrawer: true,
        onTriggerReversal: plan == null
            ? null
            : () {
                Navigator.of(context, rootNavigator: true).pop();
                unawaited(_reverseOrder(entry.orderId));
              },
      ),
    );
  }

  Future<void> _reverseOrder(String orderId) async {
    if (_isReversing) {
      return;
    }
    _isReversing = true;
    try {
      final plan = await createOrderReversalPlanner(widget.locator).plan(orderId);
      if (!mounted) {
        return;
      }
      if (plan != null) {
        await reverseOrder(
          context,
          widget.locator,
          plan: plan,
          terminalId: widget.coordinator.terminalConfig?.terminalId ?? '-',
        );
      }
      await _refreshSales();
    } finally {
      _isReversing = false;
    }
  }

  Future<void> _refreshSales() async {
    final shiftId = widget.coordinator.activeShift?.id;
    if (shiftId != null) {
      final sales = await ShiftSalesLoader(widget.locator<WalRepositoryPort>()).load(shiftId);
      if (!mounted) {
        return;
      }
      setState(() => widget.coordinator.restoreShiftSales(sales));
    }
    if (!mounted) {
      return;
    }
    _supervisorBloc
      ..add(const SupervisorConsoleExceptionsLoadRequested())
      ..add(SupervisorConsoleHistoryQueryChanged(_supervisorBloc.state.historyQuery));
  }

  @override
  Widget build(BuildContext context) {
    final activeShift = widget.coordinator.activeShift;
    final batchNum = activeShift?.batchNumber ?? 1;

    return BlocProvider<SupervisorConsoleBloc>.value(
      value: _supervisorBloc,
      child: BlocBuilder<SupervisorConsoleBloc, SupervisorConsoleState>(
        builder: (context, state) {
          final tabContent = switch (state.activeTab) {
            SupervisorTab.exceptions => OperationalExceptionDesk(
              items: state.exceptions,
              onRequestSupervisorAction: (item) {
                if (item.isPendingReturn) {
                  unawaited(_reverseOrder(item.orderId));
                  return;
                }
                if (item.isChargedAfterCancel || item.isUnresolvedPayment) {
                  _supervisorBloc.add(
                    SupervisorConsoleExceptionResolved(
                      exceptionId: item.exceptionId,
                      supervisorId: widget.coordinator.approvingSupervisorId,
                      resolvedAtServerMs: widget.locator<DualClock>().serverSyncedMs,
                      isRefunded: item.isChargedAfterCancel,
                    ),
                  );
                }
              },
            ),
            SupervisorTab.historyReversals => TransactionHistoryView(
              entries: widget.coordinator.recordedHistory,
              settledMatches: state.settledMatches,
              searchQuery: state.historyQuery,
              selectedStatus: state.historyStatus,
              onSearchChanged: (value) =>
                  _supervisorBloc.add(SupervisorConsoleHistoryQueryChanged(value)),
              onStatusSelected: (value) =>
                  _supervisorBloc.add(SupervisorConsoleHistoryStatusSelected(value)),
              onSelectEntry: (entry) => unawaited(_openTransactionDetail(entry)),
              onOpenReceiptQrScan: () {},
            ),
            SupervisorTab.endOfDay when activeShift != null => EndOfDayTabHost(
              locator: widget.locator,
              coordinator: widget.coordinator,
              shift: activeShift,
              openExceptionCount: state.exceptions.length,
              onExceptionsChanged: () =>
                  _supervisorBloc.add(const SupervisorConsoleExceptionsLoadRequested()),
            ),
            SupervisorTab.endOfDay => const SizedBox.shrink(),
          };

          return Scaffold(
            backgroundColor: PosColors.surface,
            body: SafeArea(
              child: SupervisorConsoleScreen(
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
