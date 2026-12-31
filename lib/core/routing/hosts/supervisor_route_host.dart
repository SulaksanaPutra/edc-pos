import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/end_of_day_tab_host.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_bloc.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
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
