import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/operational_exception_desk.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_detail_drawer.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_history_view.dart';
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

  @override
  void initState() {
    super.initState();
    _supervisorBloc = SupervisorConsoleBloc(walRepository: widget.locator<WalRepositoryPort>())
      ..add(const SupervisorConsoleExceptionsLoadRequested());
  }

  @override
  void dispose() {
    widget.coordinator.revokeSupervisorAccess();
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

    final operatorId = widget.coordinator.operatorId;
    final operatorName = widget.coordinator.activeOperator?.shortName;
    final terminalId = widget.coordinator.terminalConfig?.terminalId ?? '-';
    final isVoided = entry.status == TransactionStatus.voided;
    final refundedMinor = isVoided ? entry.amountMinor : 0;
    final availableMinor = entry.amountMinor - refundedMinor;

    await PosSlideOverDrawer.show<void>(
      context: context,
      title: context.strings.supervisor.transactionDetails,
      child: TransactionDetailDrawer(
        orderId: entry.orderId,
        status: entry.status,
        operatorId: operatorId,
        operatorName: operatorName,
        timestampLabel: entry.timestampLabel,
        paymentMethod: entry.paymentMethod,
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
    final openingFloat = widget.coordinator.activeShift?.openingFloatMinor.minor ?? 0;
    final currency = widget.coordinator.moneySettings.currency;
    final salesMinor = widget.coordinator.totalSalesMinor;

    return BlocProvider<SupervisorConsoleBloc>.value(
      value: _supervisorBloc,
      child: BlocBuilder<SupervisorConsoleBloc, SupervisorConsoleState>(
        builder: (context, state) {
          final tabContent = switch (state.activeTab) {
            SupervisorTab.exceptions => OperationalExceptionDesk(
              items: state.exceptions,
              onRequestSupervisorAction: (item) {
                if (item.isChargedAfterCancel || item.isUnresolvedPayment) {
                  _supervisorBloc.add(
                    SupervisorConsoleExceptionResolved(
                      exceptionId: item.exceptionId,
                      supervisorId: widget.coordinator.operatorId,
                      resolvedAtServerMs: widget.locator<DualClock>().serverSyncedMs,
                      isRefunded: item.isChargedAfterCancel,
                    ),
                  );
                }
              },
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
                    cardWalTotalMinor: Money(salesMinor, currency),
                    cardEdcTotalMinor: Money(salesMinor, currency),
                    cardAcquirerTotalMinor: Money(salesMinor, currency),
                    cardVarianceMinor: Money.zero(currency),
                    qrisWalletWalTotalMinor: Money.zero(currency),
                    qrisWalletAcquirerTotalMinor: Money.zero(currency),
                    qrisWalletVarianceMinor: Money.zero(currency),
                    expectedCashMinor: Money(openingFloat, currency),
                    countedCashMinor: Money(openingFloat, currency),
                    cashVarianceMinor: Money.zero(currency),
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
