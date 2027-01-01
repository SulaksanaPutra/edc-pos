import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/terminal_lock_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/supervisor_console/application/shift_sales_loader.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<void> resumeOpenShift(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator,
) async {
  try {
    final wal = locator<WalRepositoryPort>();
    final config = await wal.getTerminalConfig();
    final savedShift = await wal.getActiveShift();
    if (config == null || savedShift == null) {
      return;
    }
    final sales = await ShiftSalesLoader(wal).load(savedShift.id);
    if (!context.mounted) {
      return;
    }
    final isUnlocked = await showTerminalLock(
      context,
      locator,
      coordinator,
      shift: _withCurrentClock(savedShift, locator<DualClock>()),
    );
    if (!isUnlocked) {
      return;
    }
    coordinator
      ..accessMode = AccessMode.cashierAdmin
      ..terminalConfig = config
      ..restoreShiftSales(sales);
    if (context.mounted) {
      context.go(Routes.register);
    }
  } on Object {
    if (context.mounted) {
      PosToast.show(
        context,
        message: context.strings.notices.text(const Notice(NoticeCode.shiftResumeFailed)),
        tone: PosToastTone.warning,
      );
    }
  }
}

ShiftSession _withCurrentClock(ShiftSession shift, DualClock clock) {
  final openForMs = clock.serverSyncedMs - shift.openedAtServerMs;
  return shift.copyWith(openedAtMonotonicMs: clock.monotonicMs - openForMs);
}
