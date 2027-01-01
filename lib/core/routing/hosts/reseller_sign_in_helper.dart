import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_sign_in_modal.dart';
import 'package:pos/ports/reseller_account_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

bool allowsResellerSales(GetIt locator) =>
    locator.isRegistered<ResellerAccountPort>() &&
    locator.isRegistered<ActiveTenantCapabilities>() &&
    locator<ActiveTenantCapabilities>().allowResellerSales;

Future<void> signInReseller(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator,
) async {
  final wal = locator<WalRepositoryPort>();
  final config = await wal.getTerminalConfig();
  final openShift = await wal.getActiveShift();
  if (!context.mounted) {
    return;
  }
  final isCashierShiftOpen = openShift != null && !openShift.isGuestShift;
  final hasBookingSettings = config?.bookingHours != null;
  if (config == null || !hasBookingSettings || isCashierShiftOpen) {
    PosToast.show(
      context,
      message: context.strings.notices.text(
        Notice(hasBookingSettings ? NoticeCode.shiftAlreadyOpen : NoticeCode.storeSettingsMissing),
      ),
      tone: PosToastTone.warning,
    );
    return;
  }
  final session = await ResellerSignInModal.show(context, locator<ResellerAccountPort>());
  if (session == null || !context.mounted) {
    return;
  }
  coordinator.startResellerSession(session, config);
  context.go(Routes.register);
}
