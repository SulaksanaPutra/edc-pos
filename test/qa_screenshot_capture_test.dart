import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos/core/capabilities/contracts/cart_items_capability.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_language_picker.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_check_in_session.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/checkout_cart_line.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/entities/reseller_sale.dart';
import 'package:pos/domain/entities/reseller_sales_summary.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/enums/reseller_sale_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:pos/features/boot_shift/application/bootstrap_failure.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:pos/features/boot_shift/presentation/bloc/terminal_lock_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/boot_recovery_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/open_shift_pin_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/opening_float_card.dart';
import 'package:pos/features/boot_shift/presentation/widgets/operator_select_field.dart';
import 'package:pos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lock_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lockout_card.dart';
import 'package:pos/features/chaos_console/application/live_ledger_row.dart';
import 'package:pos/features/chaos_console/presentation/screens/staging_chaos_cockpit_screen.dart';
import 'package:pos/features/chaos_console/presentation/widgets/ledger_live_viewer.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/screens/cash_tender_calculator_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/dynamic_qris_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/edc_card_execution_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/split_compensation_screen.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/payment_execution/presentation/widgets/unknown_timeout_recovery_modal.dart';
import 'package:pos/features/receipt_offline/application/printer_device_info.dart';
import 'package:pos/features/receipt_offline/application/printer_fault_code.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/offline_queue_modal.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/printer_fault_recovery_card.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/printer_switch_modal.dart';
import 'package:pos/features/register/application/bloc_register_cart_gateway.dart';
import 'package:pos/features/register/capabilities/cart_table_capability.dart';
import 'package:pos/features/register/presentation/bloc/booking_lookup_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_event.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_event.dart';
import 'package:pos/features/register/presentation/bloc/coupon_redeem_bloc.dart';
import 'package:pos/features/register/presentation/bloc/custom_amount_keypad_bloc.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/booking_lookup_modal.dart';
import 'package:pos/features/register/presentation/widgets/calculation_details_popover.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_popover.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_view.dart';
import 'package:pos/features/register/presentation/widgets/cashier_session_popover.dart';
import 'package:pos/features/register/presentation/widgets/coupon_redeem_modal.dart';
import 'package:pos/features/register/presentation/widgets/custom_amount_keypad_pane.dart';
import 'package:pos/features/register/presentation/widgets/held_orders_drawer.dart';
import 'package:pos/features/register/presentation/widgets/hold_order_modal.dart';
import 'package:pos/features/register/presentation/widgets/replace_booking_modal.dart';
import 'package:pos/features/register/presentation/widgets/self_checkout_assistance_modal.dart';
import 'package:pos/features/register/presentation/widgets/sku_scanner_modal.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_bloc.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_bloc.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sales_state.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sign_in_bloc.dart';
import 'package:pos/features/reseller/presentation/screens/reseller_sales_screen.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_card.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_created_modal.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_form_modal.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_session_popover.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_sign_in_modal.dart';
import 'package:pos/features/supervisor_console/application/coa_ledger_line.dart';
import 'package:pos/features/supervisor_console/application/exception_desk_item.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_problem.dart';
import 'package:pos/features/supervisor_console/application/supervisor_tab.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/end_of_day_reconciliation_view.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/operational_exception_desk.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/reversal_card_reference_form.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/reversal_result.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_detail_drawer.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/transaction_history_view.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/reseller_account_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';
import 'package:pos/tenants/lumina/features/register/presentation/bloc/lumina_booking_lookup_bloc.dart';
import 'package:pos/tenants/lumina/features/register/presentation/widgets/lumina_booking_lookup_modal.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';
import 'package:pos/tenants/lumina/ports/lumina_booking_port.dart';
import 'package:pos/tenants/senja/features/register/capabilities/senja_product_card_capability.dart';
import 'package:pos/tenants/senja/senja_profile.dart';

import 'unit/support/cart_table_fixtures.dart';
import 'unit/support/end_of_day_fixtures.dart';
import 'unit/support/store_money_fixtures.dart';

final class _FakeBookingPort implements BookingPort {
  @override
  Future<BookingCheckInSession> createCheckInSession({required String terminalId}) async =>
      const BookingCheckInSession(
        sessionId: 'CHK-0001-QA',
        terminalId: 'POS-TERM-01',
        qrPayload: 'CHECKIN:CHK-0001-QA:POS-TERM-01:1700000000000:AABBCCDDEEFF:0123456789ABCDEF',
        issuedAtServerMs: 1700000000000,
        expiresAtServerMs: 1700000060000,
        watermark: '0123456789ABCDEF',
      );

  @override
  Stream<Booking> watchCheckInSession({required String sessionId}) => const Stream<Booking>.empty();

  @override
  Future<Result<Booking>> lookupBooking({required String code}) async => const Ok<Booking>(
    Booking(
      bookingCode: 'BK-7F4K-9M2P',
      guestName: 'Raka Pratama',
      totalAmountMinor: Money(3000000, idr),
      paidAmountMinor: Money(1500000, idr),
      remainingBalanceMinor: Money(1500000, idr),
      status: BookingStatus.depositPaid,
      scheduledTimeLabel: '21:00 WITA',
    ),
  );

  @override
  Future<Result<Booking>> confirmCheckIn({required String bookingCode, String? orderId}) async =>
      const Err<Booking>(ResultError(message: 'Unused in screenshot test'));

  @override
  Future<void> dispose() async {}
}

final class _FakeLuminaBookingPort implements LuminaBookingPort {
  const _FakeLuminaBookingPort(this.bookings);

  final List<LuminaBooking> bookings;

  @override
  Future<Result<List<LuminaBooking>>> listTodayBookings() async =>
      Ok<List<LuminaBooking>>(bookings);

  @override
  Future<Result<String>> confirmCheckIn({required String bookingCode, String? orderId}) async =>
      Ok<String>(bookingCode);
}

class _MockWalRepository extends Mock implements WalRepositoryPort {}

class _MockAttestationPort extends Mock implements AttestationPort {}

class _MockPaymentGateway extends Mock implements PaymentGatewayPort {}

class _MockConnectivity extends Mock implements ConnectivityPort {}

class _MockMasterDataSync extends Mock implements MasterDataSyncPort {}

class _FakeHeldOrderRepo implements HeldOrderRepositoryPort {
  _FakeHeldOrderRepo({List<HeldOrderSnapshot>? seed}) {
    if (seed != null) {
      for (final s in seed) {
        _store[s.order.id] = s;
      }
    }
  }

  final StreamController<int> _ctrl = StreamController<int>.broadcast();
  final Map<String, HeldOrderSnapshot> _store = <String, HeldOrderSnapshot>{};

  @override
  Future<void> parkHeldOrder({required Order order, required List<OrderLineItem> lineItems}) async {
    _store[order.id] = HeldOrderSnapshot(order: order, lineItems: lineItems);
    _ctrl.add(_store.length);
  }

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async =>
      _store.values.map((s) => s.order).toList(growable: false);

  @override
  Future<int> getHeldOrdersCount(String shiftId) async => _store.length;

  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => _ctrl.stream;

  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async =>
      _store[orderId]?.lineItems ?? const <OrderLineItem>[];

  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async {
    final resumed = _store.remove(heldOrderId);
    _ctrl.add(_store.length);
    return resumed;
  }

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async {
    final removed = _store.remove(orderId) != null;
    _ctrl.add(_store.length);
    return removed;
  }

  @override
  Future<void> dispose() => _ctrl.close();
}

const String _screenshotOrientation = String.fromEnvironment(
  'SCREENSHOT_ORIENTATION',
  defaultValue: 'landscape',
);
const String _screenshotOutDir = String.fromEnvironment(
  'SCREENSHOT_OUT_DIR',
  defaultValue: 'tools/screenshots',
);
const bool _isPortrait = _screenshotOrientation == 'portrait';
const Size _tabletSize = Size(1180, 820);
const Size _mobileSize = Size(390, 844);
const Size _defaultSize = _isPortrait ? _mobileSize : _tabletSize;
const double _keyboardHeight = 300;
final ThemeData _indonesianTheme = PosTheme.build(
  copy: LocalizedPosCopy.defaults.indonesian,
  strings: PosStrings.indonesian,
);

final List<String> _qaFindings = <String>[];
final List<String> _capturedFiles = <String>[];

Future<void> _loadFontFamily(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _loadAppFonts() async {
  await _loadFontFamily('PosDisplay', <String>['assets/fonts/Alata-Regular.ttf']);
  await _loadFontFamily('Alata', <String>['assets/fonts/Alata-Regular.ttf']);
  const sansPaths = <String>[
    'assets/fonts/InstrumentSans-Regular.ttf',
    'assets/fonts/InstrumentSans-Medium.ttf',
    'assets/fonts/InstrumentSans-SemiBold.ttf',
    'assets/fonts/InstrumentSans-Bold.ttf',
  ];
  await _loadFontFamily('PosSans', sansPaths);
  await _loadFontFamily('Instrument Sans', sansPaths);
  const monoPaths = <String>[
    'assets/fonts/SourceCodePro-Regular.ttf',
    'assets/fonts/SourceCodePro-Medium.ttf',
    'assets/fonts/SourceCodePro-SemiBold.ttf',
  ];
  await _loadFontFamily('PosMono', monoPaths);
  await _loadFontFamily('Source Code Pro', monoPaths);

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final candidateIconPaths = <String>[
    if (flutterRoot != null && flutterRoot.isNotEmpty)
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/Users/putubayu/Documents/Apps/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final iconPath in candidateIconPaths) {
    if (File(iconPath).existsSync()) {
      await _loadFontFamily('MaterialIcons', <String>[iconPath]);
      break;
    }
  }
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String relativePath, {
  double keyboardHeight = 0,
}) async {
  final resolvedPath = relativePath.replaceFirst('screenshots/', '$_screenshotOutDir/');
  final file = File(resolvedPath);
  file.parent.createSync(recursive: true);

  final errors = <FlutterErrorDetails>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = errors.add;

  try {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
  } finally {
    FlutterError.onError = prevOnError;
  }

  final pendingException = tester.takeException();
  final fatalErrors = <String>[];
  if (pendingException != null) {
    fatalErrors.add(pendingException.toString());
  }

  for (final details in errors) {
    final summary = details.exceptionAsString().split('\n').first;
    final isOverflow = summary.contains('overflowed') || summary.contains('RenderFlex');
    if (isOverflow) {
      _qaFindings.add('[$resolvedPath] $summary');
    } else {
      fatalErrors.add(details.exceptionAsString());
    }
  }

  if (find.byType(ErrorWidget).evaluate().isNotEmpty) {
    final errorWidgets = tester
        .widgetList<ErrorWidget>(find.byType(ErrorWidget))
        .map((w) => w.message)
        .toList(growable: false);
    fatalErrors.add('ErrorWidget rendered in widget tree: ${errorWidgets.join(' | ')}');
  }

  if (fatalErrors.isNotEmpty) {
    fail(
      'Refusing to capture screenshot [$resolvedPath] due to FlutterError/ErrorWidget:\n'
      '${fatalErrors.join('\n---\n')}',
    );
  }

  final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
    image.dispose();
  });
  _capturedFiles.add(
    '$resolvedPath${keyboardHeight > 0 ? ' (soft keyboard open: ${keyboardHeight.toInt()}px)' : ''}',
  );
  stdout.writeln('CAPTURED: $resolvedPath');
}

Widget _wrapScreen({
  required GlobalKey boundaryKey,
  required Widget child,
  double keyboardHeight = 0,
  ThemeData? theme,
}) {
  return MaterialApp(
    key: ValueKey<GlobalKey>(boundaryKey),
    debugShowCheckedModeBanner: false,
    theme: theme ?? PosTheme.light,
    builder: (context, inner) {
      final base = MediaQuery.of(context);
      return RepaintBoundary(
        key: boundaryKey,
        child: Stack(
          children: <Widget>[
            MediaQuery(
              data: base.copyWith(
                viewInsets: EdgeInsets.only(bottom: keyboardHeight),
                disableAnimations: true,
              ),
              child: idrMoneyBuilder(context, inner),
            ),
            if (keyboardHeight > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: keyboardHeight,
                child: const _SoftKeyboardOverlay(),
              ),
          ],
        ),
      );
    },
    home: child,
  );
}

class _SoftKeyboardOverlay extends StatelessWidget {
  const _SoftKeyboardOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Material(
        color: const Color(0xFFD5D8DF),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            children: <Widget>[
              Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEEF2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'SIMULATED SOFT KEYBOARD (viewInsets.bottom = 300px)',
                  style: TextStyle(
                    fontFamily: 'PosMono',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              for (final row in const <List<String>>[
                <String>['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
                <String>['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
                <String>['Shift', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'Del'],
              ])
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      for (final key in row)
                        Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x33000000),
                                  offset: Offset(0, 1),
                                  blurRadius: 1,
                                ),
                              ],
                            ),
                            child: Text(
                              key,
                              style: const TextStyle(
                                fontFamily: 'PosSans',
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: Row(
                  children: <Widget>[
                    _bottomKey('123', flex: 2),
                    _bottomKey('space', flex: 6),
                    _bottomKey('Done', flex: 2, isPrimary: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomKey(String label, {required int flex, bool isPrimary = false}) {
    return Expanded(
      flex: flex,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFF1D4ED8) : const Color(0xFFBCC2CD),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'PosSans',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isPrimary ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ),
    );
  }
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

const _seedConfig = TerminalConfig(
  moneySettings: idrStoreMoney,
  terminalId: 'AGT-9942',
  storeName: 'Dummy Store',
  branchCode: '104',
  registerLabel: 'Reg 01',
  defaultFloatMinor: Money(1500000, idr),
);

final _seedCashier = Operator(
  id: 'op-cashier-01',
  displayName: 'Ayu Pratiwi',
  shortName: 'Ayu P.',
  role: OperatorRole.staff,
  pinHash: Sha256Hasher.digestHex('op-cashier-01:123456'),
);

final _seedSupervisor = Operator(
  id: 'op-sup-01',
  displayName: 'Budi Santoso',
  shortName: 'Budi S.',
  role: OperatorRole.supervisor,
  pinHash: Sha256Hasher.digestHex('op-sup-01:654321'),
);

const _seedCatalog = <CatalogItem>[
  CatalogItem(
    id: 'c1',
    sku: 'BEV-001',
    name: 'Kopi Susu Gula Aren',
    categoryId: 'cat-bev',
    categoryName: 'Beverages',
    unitPriceMinor: Money(28000, idr),
  ),
  CatalogItem(
    id: 'c2',
    sku: 'BEV-002',
    name: 'Oat Milk Latte',
    categoryId: 'cat-bev',
    categoryName: 'Beverages',
    unitPriceMinor: Money(42000, idr),
  ),
  CatalogItem(
    id: 'c3',
    sku: 'BEV-003',
    name: 'Matcha Espresso Fusion',
    categoryId: 'cat-bev',
    categoryName: 'Beverages',
    unitPriceMinor: Money(46000, idr),
  ),
  CatalogItem(
    id: 'c4',
    sku: 'PST-001',
    name: 'Butter Croissant',
    categoryId: 'cat-pst',
    categoryName: 'Pastries',
    unitPriceMinor: Money(32000, idr),
  ),
  CatalogItem(
    id: 'c5',
    sku: 'PST-002',
    name: 'Sourdough Toast',
    categoryId: 'cat-pst',
    categoryName: 'Pastries',
    unitPriceMinor: Money(38000, idr),
  ),
  CatalogItem(
    id: 'c6',
    sku: 'MRC-001',
    name: 'House Blend 250g',
    categoryId: 'cat-mrc',
    categoryName: 'Beans & Merch',
    unitPriceMinor: Money(115000, idr),
  ),
];

const _seedShift = ShiftSession(
  id: 'shift-001',
  terminalId: 'AGT-9942',
  batchNumber: 12,
  batchStatus: BatchStatus.open,
  ownerOperatorId: 'op-cashier-01',
  activeOperatorId: 'op-cashier-01',
  openingFloatMinor: Money(1500000, idr),
  status: ShiftStatus.open,
  openedAtServerMs: 1735000000000,
  openedAtMonotonicMs: 1000,
);

final class _RefusingResellerAccounts implements ResellerAccountPort {
  @override
  Future<Result<ResellerSession>> signIn({
    required String resellerCode,
    required String pin,
  }) async => Err<ResellerSession>(
    ResultError(code: NoticeCode.resellerSignInRefused.wireValue, message: 'Refused'),
  );

  @override
  Future<Result<ResellerSalesSummary>> getSales(ResellerSession session) =>
      throw UnimplementedError();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('dev.steenbakker.mobile_scanner/scanner/method'),
        (call) async {
          if (call.method == 'state') return 1;
          return null;
        },
      );
    for (final eventChannel in const <String>[
      'dev.steenbakker.mobile_scanner/scanner/event',
      'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(eventChannel), (call) async => null);
    }
    await _loadAppFonts();
    registerFallbackValue(_seedShift);
    registerFallbackValue(
      const Order(
        tax: idrTax,
        id: 'fallback',
        receiptNumber: '#FB',
        shiftId: 'shift-001',
        operatorId: 'op-cashier-01',
        subtotalMinor: zeroIdr,
        discountMode: DiscountMode.none,
        discountMinor: zeroIdr,
        netTaxableMinor: zeroIdr,
        taxMinor: zeroIdr,
        cashRoundingMinor: zeroIdr,
        mdrMinor: zeroIdr,
        totalMinor: zeroIdr,
        refundableRemainingMinor: zeroIdr,
        status: OrderStatus.draft,
        version: 1,
        createdAtServerMs: 0,
        updatedAtServerMs: 0,
      ),
    );
  });

  tearDownAll(() {
    stdout
      ..writeln('\n=== QA SCREENSHOT CAPTURE SUMMARY ===')
      ..writeln('Captured: ${_capturedFiles.length} screenshots');
    for (final f in _capturedFiles) {
      stdout.writeln('  ✓ $f');
    }
    stdout.writeln('\n=== QA LAYOUT / OVERFLOW FINDINGS (${_qaFindings.length}) ===');
    for (final finding in _qaFindings) {
      stdout.writeln('  ! $finding');
    }
  });

  testWidgets('1. Bootstrap route captures', (tester) async {
    _setViewport(tester, _defaultSize);
    final sync = _MockMasterDataSync();
    final progressCtrl = StreamController<SyncProgressSnapshot>.broadcast();
    when(() => sync.progressStream).thenAnswer((_) => progressCtrl.stream);
    when(sync.syncMasterData).thenAnswer(
      (_) async => const SyncResult(
        succeeded: true,
        usedOfflineCache: false,
        operatorCount: 2,
        catalogItemCount: 6,
        syncedAtMs: 1735000005000,
      ),
    );

    final key1 = GlobalKey();
    final cubit = AppBootstrapBloc(masterDataSync: sync);
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: key1,
        child: BlocProvider<AppBootstrapBloc>.value(
          value: cubit,
          child: AppBootstrapScreen(environmentLabel: 'STAGING', onBootstrapReady: () {}),
        ),
      ),
    );
    cubit.emit(
      const AppBootstrapState(
        stage: SyncStage.fetchingCatalog,
        completedSteps: 3,
        operatorCount: 4,
        catalogItemCount: 38,
      ),
    );
    await _capture(tester, key1, 'screenshots/default/boot_shift/startup/bootstrap_loading.png');

    cubit.emit(
      const AppBootstrapState(
        stage: SyncStage.failed,
        completedSteps: 2,
        failure: BootstrapFailure.timedOut,
      ),
    );
    await _capture(tester, key1, 'screenshots/default/boot_shift/startup/bootstrap_error.png');

    unawaited(cubit.close());
    unawaited(progressCtrl.close());
  });

  testWidgets('2. Boot & Open Shift route captures (01A-01D, Lock, Elevation, Health, Scanner)', (
    tester,
  ) async {
    _setViewport(tester, _defaultSize);

    Future<OpenShiftBloc> makeOpenShiftBloc({required List<Operator> operators}) async {
      final wal = _MockWalRepository();
      final att = _MockAttestationPort();
      when(wal.getTerminalConfig).thenAnswer((_) async => _seedConfig);
      when(wal.getActiveOperators).thenAnswer((_) async => operators);
      when(wal.getActiveShift).thenAnswer((_) async => null);
      when(wal.getUnresolvedLegs).thenAnswer((_) async => <PaymentLeg>[]);
      when(wal.getLatestEodReconciliation).thenAnswer((_) async => null);
      when(() => wal.saveShiftSession(any())).thenAnswer((_) async {});
      when(att.verifyIntegrity).thenAnswer(
        (_) async => const AttestationResult(
          isDeviceTrusted: true,
          isSimBound: true,
          serverEpochMs: 1735000005000,
          deviceClockDriftMs: 42,
        ),
      );
      final cubit = OpenShiftBloc(
        walRepository: wal,
        attestationPort: att,
        dualClock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
        initialIdentity: const OpenShiftTerminalIdentity(
          storeName: 'Dummy Store',
          branchCode: '104',
          terminalId: 'AGT-9942',
        ),
      )..add(const OpenShiftInitialized());
      return cubit;
    }

    final kDefault = GlobalKey();
    final cubitDefault = await makeOpenShiftBloc(
      operators: <Operator>[_seedCashier, _seedSupervisor],
    );
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kDefault,
        child: BlocProvider<OpenShiftBloc>.value(
          value: cubitDefault,
          child: OpenShiftScreen(
            onAuthenticated: (_) {},
            onOpenTerminalHealth: () {},
            onGuestSelfCheckout: () {},
            onResellerSignIn: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kDefault,
      'screenshots/default/boot_shift/open_shift/open_shift_default.png',
    );

    if (_isPortrait) {
      await tester.tap(find.byKey(const ValueKey<String>('open-shift-login-cta')));
      await tester.pumpAndSettle();
      expect(find.byType(OpenShiftPinModal), findsOneWidget);
    }

    cubitDefault
      ..add(OpenShiftOperatorSelected(_seedCashier))
      ..add(const OpenShiftPinDigitPressed('1'))
      ..add(const OpenShiftPinDigitPressed('2'))
      ..add(const OpenShiftPinDigitPressed('3'));
    await tester.pump();
    await _capture(
      tester,
      kDefault,
      'screenshots/default/boot_shift/open_shift/open_shift_pin_active.png',
    );

    cubitDefault
      ..add(const OpenShiftPinDigitPressed('9'))
      ..add(const OpenShiftPinDigitPressed('9'))
      ..add(const OpenShiftPinDigitPressed('9'))
      ..add(const OpenShiftSubmitted());
    await tester.pump();
    await _capture(
      tester,
      kDefault,
      'screenshots/default/boot_shift/open_shift/open_shift_pin_error.png',
    );

    if (_isPortrait) {
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
    }

    final floatKey = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: floatKey,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: Center(
            child: SizedBox(
              width: 460,
              child: OpeningFloatCard(
                openingFloatMinor: 1500000,
                defaultFloatMinor: 1500000,
                priorDropMinor: 500000,
                onSelectDefault: () {},
                onSelectPriorDrop: () {},
                onCustomFloatChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey<String>('opening-float-edit-tap')));
    await tester.pumpAndSettle();
    final floatInput = find.byType(TextField).first;
    await tester.tap(floatInput);
    await tester.pump();
    await _capture(
      tester,
      floatKey,
      'screenshots/default/boot_shift/open_shift/open_shift_float_modal_focused.png',
    );

    final backspaceKey = find.byKey(const ValueKey<String>('keypad-backspace'));
    for (var i = 0; i < 7; i++) {
      await tester.tap(backspaceKey);
    }
    await tester.tap(find.text('Apply Float'));
    await tester.pump();
    await _capture(
      tester,
      floatKey,
      'screenshots/default/boot_shift/open_shift/open_shift_float_modal_error.png',
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(cubitDefault.close());

    final kEmpty = GlobalKey();
    final cubitEmpty = await makeOpenShiftBloc(operators: const <Operator>[]);
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEmpty,
        child: BlocProvider<OpenShiftBloc>.value(
          value: cubitEmpty,
          child: OpenShiftScreen(onAuthenticated: (_) {}, onOpenTerminalHealth: () {}),
        ),
      ),
    );
    await _capture(
      tester,
      kEmpty,
      'screenshots/default/boot_shift/open_shift/open_shift_empty.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(cubitEmpty.close());

    final walRec = _MockWalRepository();
    final gwRec = _MockPaymentGateway();
    const unresolvedLeg = PaymentLeg(
      id: 'leg-unresolved-1',
      orderId: '20261201042',
      legIndex: 1,
      idempotencyKey: 'idem-0042',
      tenderType: TenderType.qris,
      amountMinor: Money(145000, idr),
      fsmState: PaymentLegState.unknownTimeout,
      fsmRank: 4,
      serverEventSeq: 1,
      gatewayIntentId: 'gw-qris-9921',
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
    when(walRec.getUnresolvedLegs).thenAnswer((_) async => <PaymentLeg>[unresolvedLeg]);
    final recCubit =
        BootRecoveryBloc(
          walRepository: walRec,
          paymentGateway: gwRec,
          dualClock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
          terminalId: 'AGT-9942',
          closeSplitPayment: (_) async => false,
        )..emit(
          const BootRecoveryState(
            terminalId: 'AGT-9942',
            phase: BootRecoveryPhase.unresolved,
            unresolvedLegs: <PaymentLeg>[unresolvedLeg],
            elapsedMonotonicMs: 8000,
            statusMessage: Notice(NoticeCode.recoveryDetected),
          ),
        );
    final kRec = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kRec,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: BlocProvider<BootRecoveryBloc>.value(
            value: recCubit,
            child: BootRecoveryModal(
              onAcknowledgeAndContinue: () {},
              onRequestSupervisorBypass: (_) async => null,
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kRec,
      'screenshots/default/boot_shift/boot_recovery/boot_recovery_unresolved.png',
    );

    recCubit.emit(
      const BootRecoveryState(
        terminalId: 'AGT-9942',
        phase: BootRecoveryPhase.inquiring,
        unresolvedLegs: <PaymentLeg>[unresolvedLeg],
        elapsedMonotonicMs: 12000,
        statusMessage: Notice(NoticeCode.recoveryInquiring),
      ),
    );
    await _capture(
      tester,
      kRec,
      'screenshots/default/boot_shift/boot_recovery/boot_recovery_inquiring.png',
    );

    recCubit.emit(
      const BootRecoveryState(
        terminalId: 'AGT-9942',
        phase: BootRecoveryPhase.inquiryFailed,
        unresolvedLegs: <PaymentLeg>[unresolvedLeg],
        elapsedMonotonicMs: 18000,
        errorMessage: Notice(NoticeCode.recoveryUnreachable),
      ),
    );
    await _capture(
      tester,
      kRec,
      'screenshots/default/boot_shift/boot_recovery/boot_recovery_inquiry_failed.png',
    );

    recCubit.emit(
      const BootRecoveryState(
        terminalId: 'AGT-9942',
        phase: BootRecoveryPhase.resolved,
        elapsedMonotonicMs: 22000,
        statusMessage: Notice(NoticeCode.recoveryResolvedPaid),
      ),
    );
    await _capture(
      tester,
      kRec,
      'screenshots/default/boot_shift/boot_recovery/boot_recovery_resolved.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(recCubit.close());

    final kOpMenu = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kOpMenu,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: Padding(
            padding: EdgeInsets.all(Spacing.xl),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 360,
                child: OperatorSelectField(
                  operators: <Operator>[_seedCashier, _seedSupervisor],
                  selected: _seedCashier,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(OperatorSelectField));
    await tester.pumpAndSettle();
    await _capture(
      tester,
      kOpMenu,
      'screenshots/default/boot_shift/operator_select/operator_select_popover.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    final reprovCtrl = StreamController<SyncProgressSnapshot>.broadcast();
    final kReprov = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kReprov,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(child: SqliteReprovisionProgressDialog(progressStream: reprovCtrl.stream)),
        ),
      ),
    );
    reprovCtrl.add(
      const SyncProgressSnapshot(
        stage: SyncStage.fetchingOperators,
        message: 'Downloading active cashier and supervisor accounts...',
        completedSteps: 3,
        totalSteps: 5,
      ),
    );
    await _capture(
      tester,
      kReprov,
      'screenshots/default/boot_shift/startup/sqlite_reprovision_progress.png',
    );

    reprovCtrl.add(
      const SyncProgressSnapshot(
        stage: SyncStage.completed,
        message: 'SQLite database reprovisioned successfully.',
        completedSteps: 5,
        totalSteps: 5,
      ),
    );
    await _capture(
      tester,
      kReprov,
      'screenshots/default/boot_shift/startup/sqlite_reprovision_completed.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await reprovCtrl.close();

    final kLockCooldown = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kLockCooldown,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: Center(
            child: SizedBox(
              width: 480,
              child: TerminalLockoutCard(
                state: const PinLockoutState(
                  tier: PinLockoutTier.cooldown30s,
                  consecutiveFailures: 4,
                  remainingMs: 28000,
                ),
                onScanSupervisorOverrideQr: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kLockCooldown,
      'screenshots/default/boot_shift/terminal_lock/terminal_lockout_cooldown.png',
    );

    final kLockHard = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kLockHard,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: Center(
            child: SizedBox(
              width: 480,
              child: TerminalLockoutCard(
                state: const PinLockoutState(
                  tier: PinLockoutTier.hardLockdown,
                  consecutiveFailures: 8,
                ),
                onScanSupervisorOverrideQr: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kLockHard,
      'screenshots/default/boot_shift/terminal_lock/terminal_lockout_hard.png',
    );

    final kHealth = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kHealth,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: TerminalHealthModal(
              integrity: const TerminalIntegritySnapshot(
                deviceIntegrity: IntegrityCheckStatus.verified,
                hardwareSimBinding: IntegrityCheckStatus.verified,
                serverClockDriftMs: 42,
                walUnresolvedCount: 0,
                attestationTtlHours: 24,
              ),
              peripherals: const PeripheralHealthSnapshot(
                edcStatus: EdcHealthStatus.connected,
                edcModelLabel: 'Verifone V240m (Simulated)',
                printerStatus: PrinterStatus.paperOk,
                printerModelLabel: 'Epson TM-T82III',
              ),
              onRunQuickCheck: () {},
              onDone: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kHealth,
      'screenshots/default/boot_shift/terminal_health/terminal_health_modal.png',
    );

    final walLock = _MockWalRepository();
    when(() => walLock.saveShiftSession(any())).thenAnswer((_) async {});
    final clockLock = FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000);
    final lockoutCubit = PinLockoutBloc(
      currency: idr,
      dualClock: clockLock,
      walRepository: walLock,
      terminalId: 'AGT-9942',
      overrideSigningSecret: 'secret',
    );
    final lockCubit = TerminalLockBloc(
      initialShift: _seedShift,
      operators: <Operator>[_seedCashier, _seedSupervisor],
      walRepository: walLock,
      sessionContext: SessionContext(walRepository: walLock),
      lockoutBloc: lockoutCubit,
      clock: clockLock,
    )..add(const TerminalLockShiftRequested());
    await tester.pump();
    final kLockModal = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kLockModal,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<TerminalLockBloc>.value(value: lockCubit),
              BlocProvider<PinLockoutBloc>.value(value: lockoutCubit),
            ],
            child: TerminalLockModal(
              activeOwnerName: _seedCashier.displayName,
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kLockModal,
      'screenshots/default/boot_shift/terminal_lock/terminal_lock_modal.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(lockCubit.close());

    final elevCubit = SupervisorElevationBloc(
      operators: <Operator>[_seedSupervisor],
      allowedReasonCodes: const <StructuredReasonCode>[
        StructuredReasonCode.defectiveProduct,
        StructuredReasonCode.duplicateCharge,
        StructuredReasonCode.eodVarianceApproved,
      ],
      lockoutBloc: lockoutCubit,
      refundBounds: const SupervisorRefundBounds(
        maxRefundableMinor: 250000,
        initialAmountMinor: 100000,
      ),
    )..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.defectiveProduct));

    final kElev = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElev,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: elevCubit),
              BlocProvider<PinLockoutBloc>.value(value: lockoutCubit),
            ],
            child: SupervisorElevationModal(
              title: 'Approve Partial Refund · 20261201041',
              actionSummary: 'Approve partial refund for Order #20261201041.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElev,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_default.png',
    );

    final kElevFocused = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevFocused,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: elevCubit),
              BlocProvider<PinLockoutBloc>.value(value: lockoutCubit),
            ],
            child: SupervisorElevationModal(
              title: 'Approve Partial Refund · 20261201041',
              actionSummary: 'Approve partial refund for Order #20261201041.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    final elevTextField = find.byType(TextField);
    if (elevTextField.evaluate().isNotEmpty) {
      await tester.tap(elevTextField.first);
    }
    await _capture(
      tester,
      kElevFocused,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_focused.png',
    );

    final continuePinBtn = find.byKey(const ValueKey<String>('supervisor-continue-pin-btn'));
    if (continuePinBtn.evaluate().isNotEmpty) {
      await tester.tap(continuePinBtn);
      await tester.pumpAndSettle();
    }
    await _capture(
      tester,
      kElevFocused,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_pin_step.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(elevCubit.close());

    final velLockoutCubit = PinLockoutBloc(
      currency: idr,
      dualClock: clockLock,
      walRepository: walLock,
      terminalId: 'AGT-9942',
      overrideSigningSecret: 'secret',
    );
    final velElevCubit = SupervisorElevationBloc(
      operators: <Operator>[_seedSupervisor],
      allowedReasonCodes: const <StructuredReasonCode>[
        StructuredReasonCode.defectiveProduct,
        StructuredReasonCode.duplicateCharge,
      ],
      lockoutBloc: velLockoutCubit,
      requiresVelocityReauth: true,
    )..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.defectiveProduct));
    final kElevVel = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevVel,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: velElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: velLockoutCubit),
            ],
            child: SupervisorElevationModal(
              title: 'Approve Void · 20261201041',
              actionSummary: 'Velocity suspicion requires secondary confirmation.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElevVel,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_velocity_reauth.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(velElevCubit.close());
    unawaited(velLockoutCubit.close());

    final consoleLockoutCubit = PinLockoutBloc(
      currency: idr,
      dualClock: clockLock,
      walRepository: walLock,
      terminalId: 'AGT-9942',
      overrideSigningSecret: 'secret',
    );
    final consoleElevCubit = SupervisorElevationBloc(
      operators: <Operator>[_seedSupervisor],
      allowedReasonCodes: const <StructuredReasonCode>[StructuredReasonCode.eodVarianceApproved],
      lockoutBloc: consoleLockoutCubit,
    )..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.eodVarianceApproved));
    final kElevConsole = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevConsole,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: consoleElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: consoleLockoutCubit),
            ],
            child: SupervisorElevationModal(
              title: 'Supervisor Elevation Required',
              actionSummary: 'Enter a Supervisor PIN to access Supervisor Console & EOD.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElevConsole,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_console_details.png',
    );
    final consoleContinueBtn = find.byKey(const ValueKey<String>('supervisor-continue-pin-btn'));
    if (consoleContinueBtn.evaluate().isNotEmpty) {
      await tester.tap(consoleContinueBtn);
      await tester.pumpAndSettle();
    }
    await _capture(
      tester,
      kElevConsole,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_console_pin.png',
    );

    final kElevClosing = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevClosing,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: consoleElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: consoleLockoutCubit),
            ],
            child: SupervisorElevationModal(
              key: UniqueKey(),
              title: 'Approve Difference & Close Batch',
              actionSummary:
                  'Approve closing this batch with totals that do not match or could not be checked.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElevClosing,
      'screenshots/default/supervisor/end_of_day/supervisor_eod_approval.png',
    );

    final kElevVoid = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevVoid,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: consoleElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: consoleLockoutCubit),
            ],
            child: SupervisorElevationModal(
              key: UniqueKey(),
              title: 'Approve Void',
              actionSummary: 'Cancel this sale and return all of the money.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElevVoid,
      'screenshots/default/supervisor/transactions/supervisor_void_approval.png',
    );

    final kElevRefund = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevRefund,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: consoleElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: consoleLockoutCubit),
            ],
            child: SupervisorElevationModal(
              key: UniqueKey(),
              title: 'Approve Refund',
              actionSummary: 'Return money for this sale to the customer.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElevRefund,
      'screenshots/default/supervisor/transactions/supervisor_refund_approval.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(consoleElevCubit.close());
    unawaited(consoleLockoutCubit.close());

    final lockedOutCubit = PinLockoutBloc(
      currency: idr,
      dualClock: clockLock,
      walRepository: walLock,
      terminalId: 'AGT-9942',
      overrideSigningSecret: 'secret',
    )..emit(const PinLockoutState(tier: PinLockoutTier.hardLockdown, consecutiveFailures: 6));
    final lockedElevCubit = SupervisorElevationBloc(
      operators: <Operator>[_seedSupervisor],
      allowedReasonCodes: const <StructuredReasonCode>[StructuredReasonCode.eodVarianceApproved],
      lockoutBloc: lockedOutCubit,
    )..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.eodVarianceApproved));
    final kElevLocked = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kElevLocked,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: lockedElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: lockedOutCubit),
            ],
            child: SupervisorElevationModal(
              title: 'Supervisor Elevation Required',
              actionSummary: 'Terminal is locked.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kElevLocked,
      'screenshots/default/boot_shift/supervisor_unlock/supervisor_elevation_locked_out.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(lockedElevCubit.close());
    unawaited(lockedOutCubit.close());
    unawaited(lockoutCubit.close());

    final kBadge = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kBadge,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: BarcodeAndQrScannerModal(
              mode: ScannerMode.operatorBadgeScan,
              operators: <Operator>[_seedCashier, _seedSupervisor],
              onScanResult: (_) {},
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kBadge,
      'screenshots/default/boot_shift/operator_select/operator_badge_scanner_default.png',
    );

    final kBadgeKb = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kBadgeKb,
        keyboardHeight: _keyboardHeight,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: BarcodeAndQrScannerModal(
              mode: ScannerMode.operatorBadgeScan,
              operators: <Operator>[_seedCashier, _seedSupervisor],
              onScanResult: (_) {},
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    final badgeField = find.byType(TextField);
    if (badgeField.evaluate().isNotEmpty) {
      await tester.tap(badgeField.first);
    }
    await _capture(
      tester,
      kBadgeKb,
      'screenshots/default/boot_shift/operator_select/operator_badge_scanner_keyboard_open.png',
      keyboardHeight: _keyboardHeight,
    );
  });

  testWidgets(
    '3. Register route captures (02A, Keypad, Search, Drawers, Popovers, Scanner, Mobile)',
    (tester) async {
      Future<void> pumpRegister(
        GlobalKey key, {
        required Size size,
        required List<CatalogItem> catalog,
        required bool addCartItems,
        double keyboardHeight = 0,
        ThemeData? theme,
        String storeName = 'Dummy Store',
        Booking? booking,
        List<CatalogItem>? cartItems,
        CatalogCardCapability? catalogCard,
        CartItemsCapability? cartItemsView,
        Future<void> Function(CartBloc cart, CatalogBloc cat)? afterPump,
      }) async {
        _setViewport(tester, size);
        final wal = _MockWalRepository();
        when(wal.getActiveCatalogCategories).thenAnswer(
          (_) async => catalog.isEmpty
              ? const <CatalogItemCategory>[]
              : const <CatalogItemCategory>[
                  CatalogItemCategory(id: 'cat-bev', name: 'Beverages'),
                  CatalogItemCategory(id: 'cat-pst', name: 'Pastries'),
                  CatalogItemCategory(id: 'cat-mrc', name: 'Beans & Merch'),
                ],
        );
        when(wal.getActiveCatalogItems).thenAnswer((_) async => catalog);
        final heldRepo = _FakeHeldOrderRepo();
        final catalogBloc = CatalogBloc(walRepository: wal)..add(const CatalogLoadRequested());
        final cartBloc = CartBloc(
          settings: idrStoreMoney,
          heldOrderDao: heldRepo,
          clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
          shiftId: 'shift-001',
          operatorId: _seedCashier.id,
        )..add(const CartStarted());

        cartItems?.map(CartItemAdded.new).forEach(cartBloc.add);
        if (addCartItems && catalog.length >= 2) {
          cartBloc
            ..add(CartItemAdded(catalog[0]))
            ..add(CartItemAdded(catalog[0]))
            ..add(CartItemAdded(catalog[1]));
        }
        if (booking != null) {
          cartBloc.add(CartBookingApplied(booking));
        }

        await tester.pumpWidget(
          _wrapScreen(
            boundaryKey: key,
            keyboardHeight: keyboardHeight,
            theme: theme,
            child: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CatalogBloc>.value(value: catalogBloc),
                BlocProvider<CartBloc>.value(value: cartBloc),
                BlocProvider<CustomAmountKeypadBloc>(create: (_) => CustomAmountKeypadBloc()),
              ],
              child: RegisterScreen(
                storeName: storeName,
                registerLabel: 'Reg 01',
                cashierShortName: 'Ayu P.',
                orderNumber: '20261201042',
                exceptionCount: 2,
                offlineQueuedCount: 1,
                onSessionTap: () {},
                onLanguageTap: () {},
                onScanBarcode: () {},
                onOpenHeldOrders: () {},
                onTaxInfoPressed: () {},
                onHoldOrder: () {},
                keypadChild: const CustomAmountKeypadPane(),
                catalogCard: catalogCard,
                cartItems: cartItemsView,
                onSplitPayment: () {},
                onCharge: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (afterPump != null) {
          await afterPump(cartBloc, catalogBloc);
        }
        addTearDown(() async {
          await cartBloc.close();
          await catalogBloc.close();
          await heldRepo.dispose();
        });
      }

      final kDefault = GlobalKey();
      await pumpRegister(kDefault, size: _defaultSize, catalog: _seedCatalog, addCartItems: true);
      await _capture(tester, kDefault, 'screenshots/default/register/catalog/register_default.png');

      final kIndonesian = GlobalKey();
      await pumpRegister(
        kIndonesian,
        size: _defaultSize,
        catalog: _seedCatalog,
        addCartItems: true,
        theme: _indonesianTheme,
      );
      await _capture(
        tester,
        kIndonesian,
        'screenshots/default/register/language/register_indonesian.png',
      );

      PosTokenResolver.activate(SenjaProfile.profile.tokens);
      final kSeatCredit = GlobalKey();
      await pumpRegister(
        kSeatCredit,
        size: _defaultSize,
        catalog: _seedCatalog,
        addCartItems: true,
        theme: PosTheme.build(copy: SenjaProfile.profile.copy.english),
        storeName: 'Kolam Senja',
        booking: const Booking(
          bookingCode: 'BK-5H2M-7P9X',
          guestName: 'Ayu Lestari',
          totalAmountMinor: Money(2000000, idr),
          paidAmountMinor: Money(2000000, idr),
          remainingBalanceMinor: zeroIdr,
          creditMinor: Money(2000000, idr),
          status: BookingStatus.paid,
        ),
      );
      await _capture(
        tester,
        kSeatCredit,
        'screenshots/senja/register/catalog/register_seat_credit.png',
      );

      final senjaScene = mockSenjaScene();
      final senjaMenu = mockSenjaMenu();
      await cacheSenjaImages(tester, senjaScene);
      final senjaTable = CartTableBloc(tablePort: FakeCartTablePort(senjaScene));
      addTearDown(senjaTable.close);
      senjaTable.add(const CartTableLoadRequested());
      await tester.pump();
      CatalogItem dish(String sku) => senjaMenu.firstWhere((item) => item.sku == sku);
      Future<void> captureTable(
        String path,
        List<String> skus, {
        Future<void> Function()? open,
      }) async {
        final key = GlobalKey();
        await pumpRegister(
          key,
          size: _defaultSize,
          catalog: senjaMenu,
          addCartItems: false,
          theme: PosTheme.build(copy: SenjaProfile.profile.copy.english),
          storeName: 'Kolam Senja',
          cartItems: <CatalogItem>[for (final sku in skus) dish(sku)],
          catalogCard: const SenjaProductCardCapability(),
          cartItemsView: CartTableCapability(table: senjaTable),
        );
        await open?.call();
        await _capture(tester, key, path);
      }

      const fullTable = <String>[
        'CKT-NEG',
        'CKT-SPR',
        'BEV-IPA',
        'FD-SLI',
        'FD-FRI',
        'BTL-CHP',
        'CKT-NEG',
      ];
      await captureTable(
        'screenshots/senja/register/table/register_table_one_item.png',
        const <String>['CKT-NEG'],
      );
      await captureTable(
        'screenshots/senja/register/table/register_table_three_items.png',
        const <String>['CKT-SPR', 'BEV-IPA', 'FD-FRI'],
      );
      await captureTable('screenshots/senja/register/table/register_table_full.png', fullTable);
      await captureTable(
        'screenshots/senja/register/table/register_table_more_items.png',
        const <String>[...fullTable, 'ENTRY', 'CKT-MAR'],
      );
      await captureTable(
        'screenshots/senja/register/table/register_table_entry.png',
        const <String>['ENTRY', 'CKT-MAR', 'CKT-WHI', 'FD-FRI'],
      );
      await captureTable(
        'screenshots/senja/register/table/register_table_item_popover.png',
        fullTable,
        open: () async {
          if (_isPortrait) {
            return;
          }
          await tester.tap(find.byType(CartTableItemView).last, warnIfMissed: false);
          await tester.pumpAndSettle();
          expect(find.byType(CartTableItemPopover), findsOneWidget);
        },
      );
      PosTokenResolver.activate(PosTokenResolver.defaults);

      final kLanguage = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kLanguage,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: Center(
              child: PosLanguagePicker(selected: AppLanguage.english, onSelected: (_) {}),
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kLanguage,
        'screenshots/default/register/language/language_picker_default.png',
      );

      final kEmpty = GlobalKey();
      await pumpRegister(
        kEmpty,
        size: _defaultSize,
        catalog: const <CatalogItem>[],
        addCartItems: false,
      );
      await _capture(tester, kEmpty, 'screenshots/default/register/catalog/register_empty.png');

      final kSearch = GlobalKey();
      await pumpRegister(kSearch, size: _defaultSize, catalog: _seedCatalog, addCartItems: true);
      final searchField = find.byType(TextField).first;
      await tester.tap(searchField);
      await tester.enterText(searchField, 'Latte');
      await tester.pump();
      await _capture(
        tester,
        kSearch,
        'screenshots/default/register/search/register_search_focused.png',
      );

      final kSearchKb = GlobalKey();
      await pumpRegister(
        kSearchKb,
        size: _defaultSize,
        catalog: _seedCatalog,
        addCartItems: true,
        keyboardHeight: _keyboardHeight,
      );
      await tester.tap(find.byType(TextField).first);
      await _capture(
        tester,
        kSearchKb,
        'screenshots/default/register/search/register_search_keyboard_open.png',
        keyboardHeight: _keyboardHeight,
      );

      final kKeypad = GlobalKey();
      await pumpRegister(kKeypad, size: _defaultSize, catalog: _seedCatalog, addCartItems: true);
      final keypadTab = find.text('Keypad');
      if (keypadTab.evaluate().isNotEmpty) {
        await tester.tap(keypadTab.first);
        await tester.pumpAndSettle();
      }
      await _capture(
        tester,
        kKeypad,
        'screenshots/default/register/keypad/register_keypad_tab.png',
      );

      final kKeypadKb = GlobalKey();
      await pumpRegister(
        kKeypadKb,
        size: _defaultSize,
        catalog: _seedCatalog,
        addCartItems: true,
        keyboardHeight: _keyboardHeight,
      );
      if (find.text('Keypad').evaluate().isNotEmpty) {
        await tester.tap(find.text('Keypad').first);
        await tester.pumpAndSettle();
      }
      final noteField = find.byType(TextField);
      if (noteField.evaluate().isNotEmpty) {
        await tester.tap(noteField.last);
      }
      await _capture(
        tester,
        kKeypadKb,
        'screenshots/default/register/keypad/register_keypad_note_keyboard_open.png',
        keyboardHeight: _keyboardHeight,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final kMobile = GlobalKey();
      await pumpRegister(kMobile, size: _mobileSize, catalog: _seedCatalog, addCartItems: true);
      await _capture(
        tester,
        kMobile,
        'screenshots/default/register/catalog/register_mobile_default.png',
      );

      final dockFinder = find.byKey(const ValueKey<String>('pos-review-cart-btn'));
      expect(dockFinder, findsOneWidget);
      await tester.tap(dockFinder);
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kMobile,
        'screenshots/default/register/cart/register_mobile_cart_sheet.png',
      );

      _setViewport(tester, _defaultSize);

      const heldOrder = Order(
        tax: idrTax,
        id: 'held-1',
        receiptNumber: '20261201042',
        shiftId: 'shift-001',
        operatorId: 'op-cashier-01',
        subtotalMinor: Money(70000, idr),
        discountMode: DiscountMode.none,
        discountMinor: zeroIdr,
        netTaxableMinor: Money(70000, idr),
        taxMinor: Money(7700, idr),
        cashRoundingMinor: zeroIdr,
        mdrMinor: zeroIdr,
        totalMinor: Money(77700, idr),
        refundableRemainingMinor: Money(77700, idr),
        status: OrderStatus.draft,
        version: 1,
        createdAtServerMs: 1735000000000,
        updatedAtServerMs: 1735000000000,
      );
      final heldRepoPop = _FakeHeldOrderRepo(
        seed: <HeldOrderSnapshot>[
          const HeldOrderSnapshot(
            order: heldOrder,
            lineItems: <OrderLineItem>[
              OrderLineItem(
                id: 'hl-1',
                orderId: 'held-1',
                catalogItemId: 'c2',
                sku: 'BEV-002',
                name: 'Oat Milk Latte',
                unitPriceMinor: Money(42000, idr),
                quantity: 1,
                lineTotalMinor: Money(42000, idr),
              ),
            ],
          ),
        ],
      );
      final cartHeld = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: heldRepoPop,
        clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
        shiftId: 'shift-001',
        operatorId: _seedCashier.id,
      )..add(const CartStarted());
      await tester.pump();
      final kHeldPop = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kHeldPop,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<CartBloc>.value(value: cartHeld, child: const HeldOrdersDrawer()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kHeldPop,
        'screenshots/default/register/held_orders/held_orders_drawer_default.png',
      );

      final kHeldKb = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kHeldKb,
          keyboardHeight: _keyboardHeight,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<CartBloc>.value(value: cartHeld, child: const HeldOrdersDrawer()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final heldField = find.byType(TextField);
      if (heldField.evaluate().isNotEmpty) {
        await tester.tap(heldField.first);
      }
      await _capture(
        tester,
        kHeldKb,
        'screenshots/default/register/held_orders/held_orders_drawer_keyboard_open.png',
        keyboardHeight: _keyboardHeight,
      );

      final heldRepoEmpty = _FakeHeldOrderRepo();
      final cartHeldEmpty = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: heldRepoEmpty,
        clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
        shiftId: 'shift-001',
        operatorId: _seedCashier.id,
      )..add(const CartStarted());
      final kHeldEmpty = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kHeldEmpty,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<CartBloc>.value(
              value: cartHeldEmpty,
              child: const HeldOrdersDrawer(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kHeldEmpty,
        'screenshots/default/register/held_orders/held_orders_drawer_empty.png',
      );

      final cartHoldModal =
          CartBloc(
              settings: idrStoreMoney,
              heldOrderDao: heldRepoEmpty,
              clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
              shiftId: 'shift-001',
              operatorId: _seedCashier.id,
            )
            ..add(CartItemAdded(_seedCatalog[0]))
            ..add(CartItemAdded(_seedCatalog[0]))
            ..add(CartItemAdded(_seedCatalog[1]));
      await tester.pump();
      final kHoldModal = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kHoldModal,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<CartBloc>.value(
              value: cartHoldModal,
              child: const HoldOrderModal(orderNumber: '20261201042'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kHoldModal,
        'screenshots/default/register/held_orders/hold_order_modal_default.png',
      );

      final kHoldModalKb = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kHoldModalKb,
          keyboardHeight: _keyboardHeight,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<CartBloc>.value(
              value: cartHoldModal,
              child: const HoldOrderModal(orderNumber: '20261201042'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final holdNoteField = find.byKey(const ValueKey<String>('hold-order-note-field'));
      if (holdNoteField.evaluate().isNotEmpty) {
        await tester.tap(holdNoteField.first);
      }
      await _capture(
        tester,
        kHoldModalKb,
        'screenshots/default/register/held_orders/hold_order_modal_keyboard_open.png',
        keyboardHeight: _keyboardHeight,
      );
      unawaited(cartHoldModal.close());
      unawaited(cartHeld.close());
      unawaited(cartHeldEmpty.close());
      unawaited(heldRepoPop.dispose());
      unawaited(heldRepoEmpty.dispose());

      final walSku = _MockWalRepository();
      when(walSku.getActiveCatalogCategories).thenAnswer(
        (_) async => const <CatalogItemCategory>[
          CatalogItemCategory(id: 'cat-bev', name: 'Beverages'),
          CatalogItemCategory(id: 'cat-pst', name: 'Pastries'),
          CatalogItemCategory(id: 'cat-mrc', name: 'Beans & Merch'),
        ],
      );
      when(walSku.getActiveCatalogItems).thenAnswer((_) async => _seedCatalog);
      final catSku = CatalogBloc(walRepository: walSku)..add(const CatalogLoadRequested());
      final heldSku = _FakeHeldOrderRepo();
      final cartSku = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: heldSku,
        clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
        shiftId: 'shift-001',
        operatorId: _seedCashier.id,
      )..add(const CartStarted());
      final kSku = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kSku,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CatalogBloc>.value(value: catSku),
                BlocProvider<CartBloc>.value(value: cartSku),
              ],
              child: const SkuScannerModal(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kSku,
        'screenshots/default/register/sku_scanner/sku_scanner_modal_default.png',
      );

      final kSkuKb = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kSkuKb,
          keyboardHeight: _keyboardHeight,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CatalogBloc>.value(value: catSku),
                BlocProvider<CartBloc>.value(value: cartSku),
              ],
              child: const SkuScannerModal(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final skuField = find.byType(TextField);
      if (skuField.evaluate().isNotEmpty) {
        await tester.tap(skuField.first);
      }
      await _capture(
        tester,
        kSkuKb,
        'screenshots/default/register/sku_scanner/sku_scanner_modal_keyboard_open.png',
        keyboardHeight: _keyboardHeight,
      );

      final bookingPort = _FakeBookingPort();
      final bookingCubitDefault = BookingLookupBloc(
        bookingPort: bookingPort,
        terminalId: 'POS-TERM-01',
      )..add(const BookingLookupSessionStarted());
      await tester.pump();
      final kBookingDefault = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kBookingDefault,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<BookingLookupBloc>.value(
              value: bookingCubitDefault,
              child: BookingLookupModal(onProceedToPayment: (_) {}),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await _capture(
        tester,
        kBookingDefault,
        'screenshots/default/register/booking_lookup/booking_lookup_modal_default.png',
      );

      final bookingCubitFound = BookingLookupBloc(
        bookingPort: bookingPort,
        terminalId: 'POS-TERM-01',
      )..add(const BookingLookupCodeSubmitted('BK-7F4K-9M2P'));
      await tester.pump();
      final kBookingFound = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kBookingFound,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: BlocProvider<BookingLookupBloc>.value(
              value: bookingCubitFound,
              child: BookingLookupModal(onProceedToPayment: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kBookingFound,
        'screenshots/default/register/booking_lookup/booking_lookup_modal_found.png',
      );

      final kBookingReplace = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kBookingReplace,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: ReplaceBookingModal(
              currentGuestName: 'Raka Pratama',
              nextGuestName: 'Dewi Lestari',
              onKeep: () {},
              onReplace: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kBookingReplace,
        'screenshots/default/register/booking_lookup/replace_booking_modal_default.png',
      );
      await tester.runAsync(() async {
        await bookingCubitDefault.close();
        await bookingCubitFound.close();
      });

      const luminaBookings = <LuminaBooking>[
        LuminaBooking(
          code: 'APT-104',
          clientName: 'Maya Kartika',
          stylistName: 'Nadia',
          serviceName: 'Balayage Color',
          timeSlot: '10:30 AM',
          price: Money(65000000, idr),
          statusLabel: 'Arrived',
        ),
        LuminaBooking(
          code: 'APT-108',
          clientName: 'Dewi Lestari',
          stylistName: 'Rina',
          serviceName: 'Japanese Head Spa',
          timeSlot: '11:00 AM',
          price: Money(35000000, idr),
          statusLabel: 'Checked In',
        ),
      ];
      PosTokenResolver.activate(LuminaProfile.profile.tokens);
      for (final (bookings, path) in <(List<LuminaBooking>, String)>[
        (
          luminaBookings,
          'screenshots/lumina/register/booking_lookup/booking_lookup_modal_default.png',
        ),
        (
          const <LuminaBooking>[],
          'screenshots/lumina/register/booking_lookup/booking_lookup_modal_empty.png',
        ),
      ]) {
        final luminaBloc = LuminaBookingLookupBloc(bookingPort: _FakeLuminaBookingPort(bookings))
          ..add(const LuminaBookingLookupLoaded());
        final luminaCart = CartBloc(
          settings: idrStoreMoney,
          heldOrderDao: _FakeHeldOrderRepo(),
          clock: FakeDualClock(),
          shiftId: 'shift-qa',
          operatorId: 'op-qa',
        );
        await tester.pump();
        final kLumina = GlobalKey();
        await tester.pumpWidget(
          _wrapScreen(
            boundaryKey: kLumina,
            theme: PosTheme.build(copy: LuminaProfile.profile.copy.english),
            child: Scaffold(
              backgroundColor: PosColors.scrim,
              body: BlocProvider<LuminaBookingLookupBloc>.value(
                value: luminaBloc,
                child: LuminaBookingLookupModal(cartGateway: BlocRegisterCartGateway(luminaCart)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await _capture(tester, kLumina, path);
        await tester.runAsync(() async {
          await luminaBloc.close();
          await luminaCart.close();
        });
      }

      PosTokenResolver.activate(PosTokenResolver.defaults);
      final couponRedeemCubit = CouponRedeemBloc(terminalId: 'POS-TERM-01');
      final kCouponModal = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kCouponModal,
          child: Scaffold(
            backgroundColor: PosColors.scrim,
            body: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CartBloc>.value(value: cartSku),
                BlocProvider<CouponRedeemBloc>.value(value: couponRedeemCubit),
              ],
              child: const CouponRedeemModal(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kCouponModal,
        'screenshots/default/register/cart/coupon_redeem_modal_default.png',
      );
      await tester.runAsync(couponRedeemCubit.close);

      final kSessionPop = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kSessionPop,
          child: Scaffold(
            backgroundColor: PosColors.surfaceSubtle,
            body: CashierSessionPopover(
              anchorRect: const Rect.fromLTWH(20, 16, 200, 48),
              operatorName: _seedCashier.displayName,
              operatorRole: 'CASHIER',
              shiftLabel: '#12',
              shiftStartedTimeLabel: '08:00',
              uptimeLabel: '2h 14m',
              openingFloatMinor: 1500000,
              exceptionCount: 2,
              enableChaosEntry: true,
              onClose: () {},
              onLockTerminal: () {},
              onOpenDiagnostics: () {},
              onOpenSupervisorConsole: () {},
              onOpenChaosConsole: () {},
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kSessionPop,
        'screenshots/default/register/session_menu/cashier_session_popover.png',
      );

      final kResellerPop = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kResellerPop,
          child: Scaffold(
            backgroundColor: PosColors.surfaceSubtle,
            body: ResellerSessionPopover(
              anchorRect: const Rect.fromLTWH(20, 16, 200, 48),
              resellerName: 'Test Reseller',
              onClose: () {},
              onOpenSales: () {},
              onSignOut: () {},
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kResellerPop,
        'screenshots/default/reseller/session_menu/reseller_session_popover.png',
      );

      final kResellerSignIn = GlobalKey();
      final resellerSignInBloc = ResellerSignInBloc(accounts: _RefusingResellerAccounts());
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kResellerSignIn,
          child: Scaffold(
            backgroundColor: PosColors.surfaceSubtle,
            body: Center(
              child: BlocProvider<ResellerSignInBloc>.value(
                value: resellerSignInBloc,
                child: const ResellerSignInModal(),
              ),
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kResellerSignIn,
        'screenshots/default/reseller/sign_in/reseller_sign_in_default.png',
      );
      resellerSignInBloc.add(const ResellerSignInCodeChanged('RS-123'));
      for (var i = 0; i < ResellerSignInState.pinLength; i++) {
        resellerSignInBloc.add(const ResellerSignInPinDigitPressed('0'));
      }
      resellerSignInBloc.add(const ResellerSignInSubmitted());
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kResellerSignIn,
        'screenshots/default/reseller/sign_in/reseller_sign_in_refused.png',
      );
      await tester.runAsync(resellerSignInBloc.close);

      final kResellerBooking = GlobalKey();
      final formNow = DateTime(2030, 5, 20, 10, 5);
      final resellerFormBloc = ResellerBookingFormBloc(
        clock: FakeDualClock(initialServerSyncedMs: formNow.millisecondsSinceEpoch),
        initialDraft: const ResellerBookingDraft(),
        bookingHours: testBookingHours,
        totalMinor: const Money(150000, idr),
        createUnpaidBooking: (_) async => const Err<Booking>(ResultError(message: 'offline')),
      );
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kResellerBooking,
          child: Scaffold(
            backgroundColor: PosColors.surfaceSubtle,
            body: Center(
              child: BlocProvider<ResellerBookingFormBloc>.value(
                value: resellerFormBloc,
                child: const ResellerBookingFormModal(),
              ),
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kResellerBooking,
        'screenshots/default/reseller/booking_form/reseller_booking_form_default.png',
      );
      resellerFormBloc
        ..add(ResellerBookingFormDaySelected(DateTime(2030, 5, 20)))
        ..add(const ResellerBookingFormTimeSelected(9 * 60));
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kResellerBooking,
        'screenshots/default/reseller/booking_form/reseller_booking_form_time_past.png',
      );
      resellerFormBloc
        ..add(ResellerBookingFormDaySelected(DateTime(2030, 5, 21)))
        ..add(const ResellerBookingFormPlanSelected(ResellerPaymentPlan.partial));
      await tester.pumpAndSettle();
      await _capture(
        tester,
        kResellerBooking,
        'screenshots/default/reseller/booking_form/reseller_booking_form_part.png',
      );
      await tester.runAsync(resellerFormBloc.close);

      final kBookingCreated = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kBookingCreated,
          child: Scaffold(
            backgroundColor: PosColors.surfaceSubtle,
            body: const Center(
              child: ResellerBookingCreatedModal(
                booking: Booking(
                  bookingCode: 'BK-48213',
                  guestName: 'Dewi Lestari',
                  scheduledTimeLabel: '21 May 2030, 09:00 WITA',
                  totalAmountMinor: Money(150000, idr),
                  paidAmountMinor: Money(0, idr),
                  remainingBalanceMinor: Money(150000, idr),
                  status: BookingStatus.pendingPayment,
                ),
              ),
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kBookingCreated,
        'screenshots/default/reseller/booking_form/reseller_booking_created.png',
      );

      Money rupiah(int minor) => Money(minor, idr);
      ResellerSale resellerSale(
        String name,
        ResellerSaleStatus status,
        int refunded,
        int reversed, {
        int paid = 150000,
      }) => ResellerSale(
        bookingCode: 'BK-48213',
        guestName: name,
        scheduledTimeLabel: '21 May 2030, 09:00 WITA',
        soldAtMs: 1905382800000,
        amountMinor: rupiah(150000),
        paidAmountMinor: rupiah(paid),
        refundedMinor: rupiah(refunded),
        commissionMinor: rupiah(paid ~/ 10),
        commissionPendingMinor: rupiah((150000 - paid) ~/ 10),
        commissionReversedMinor: rupiah(reversed),
        status: status,
      );
      for (final (path, state) in <(String, ResellerSalesState)>[
        (
          'screenshots/default/reseller/my_sales/my_sales_default.png',
          ResellerSalesState(
            summary: ResellerSalesSummary(
              todaySalesMinor: rupiah(325000),
              todayCommissionMinor: rupiah(32500),
              sales: <ResellerSale>[
                resellerSale('Dewi Lestari', ResellerSaleStatus.paid, 0, 0),
                resellerSale('Ketut Wirawan', ResellerSaleStatus.partlyPaid, 0, 0, paid: 75000),
                resellerSale('Sari Utami', ResellerSaleStatus.unpaid, 0, 0, paid: 0),
                resellerSale('Budi Santoso', ResellerSaleStatus.partiallyRefunded, 50000, 5000),
                resellerSale('Maya Kartika', ResellerSaleStatus.refunded, 150000, 15000),
              ],
            ),
          ),
        ),
        (
          'screenshots/default/reseller/my_sales/my_sales_empty.png',
          ResellerSalesState(
            summary: ResellerSalesSummary(
              todaySalesMinor: rupiah(0),
              todayCommissionMinor: rupiah(0),
              sales: const <ResellerSale>[],
            ),
          ),
        ),
        (
          'screenshots/default/reseller/my_sales/my_sales_offline.png',
          const ResellerSalesState(errorNotice: Notice(NoticeCode.resellerSalesUnavailable)),
        ),
      ]) {
        final key = GlobalKey();
        await tester.pumpWidget(
          _wrapScreen(
            boundaryKey: key,
            child: ResellerSalesScreen(state: state, onRefresh: () {}, onBackToRegister: () {}),
          ),
        );
        await _capture(tester, key, path);
      }

      cartSku.add(CartItemAdded(_seedCatalog[0]));
      await tester.pump();
      final kCalcPop = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: kCalcPop,
          child: Scaffold(
            backgroundColor: PosColors.surfaceSubtle,
            body: Center(
              child: SizedBox(
                width: 360,
                child: BlocProvider<CartBloc>.value(
                  value: cartSku,
                  child: Material(
                    color: PosColors.surfaceContainer,
                    borderRadius: Radii.cardRadius,
                    child: Padding(
                      padding: EdgeInsets.all(Spacing.md),
                      child: const CalculationDetailsPopover(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await _capture(
        tester,
        kCalcPop,
        'screenshots/default/register/cart/calculation_details_popover.png',
      );

      unawaited(catSku.close());
      unawaited(cartSku.close());
      unawaited(heldSku.dispose());
    },
  );

  testWidgets('4. Payment route captures (Choose, Cash, QRIS, EDC, Split, Compensation, Timeout)', (
    tester,
  ) async {
    _setViewport(tester, _defaultSize);

    final kChoose = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kChoose,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: ChoosePaymentMethodModal(
              orderNumber: '20261201042',
              totalDueMinor: 108780,
              cashRoundingDeltaMinor: 20,
              dualClock: FakeDualClock(
                initialMonotonicMs: 1000,
                initialServerSyncedMs: 1735000005000,
              ),
              onTenderSelected: (_) {},
              onOpenSplitPayment: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kChoose,
      'screenshots/default/payment/choose_method/choose_method_modal.png',
    );

    final kChooseIndonesian = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kChooseIndonesian,
        theme: _indonesianTheme,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: ChoosePaymentMethodModal(
              orderNumber: '20261201042',
              totalDueMinor: 108780,
              cashRoundingDeltaMinor: 20,
              dualClock: FakeDualClock(
                initialMonotonicMs: 1000,
                initialServerSyncedMs: 1735000005000,
              ),
              onTenderSelected: (_) {},
              onOpenSplitPayment: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kChooseIndonesian,
      'screenshots/default/payment/choose_method/choose_method_indonesian.png',
    );

    final kCash = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kCash,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: CashTenderCalculatorScreen(
            grossSalesMinor: 98000,
            taxMinor: 10780,
            onBack: () {},
            onCompleteCashPayment:
                ({required tenderedMinor, required changeDueMinor, required journal}) {},
          ),
        ),
      ),
    );
    await _capture(tester, kCash, 'screenshots/default/payment/cash/cash_tender_default.png');

    final hundredBtn = find.text('Rp 150.000');
    if (hundredBtn.evaluate().isNotEmpty) {
      await tester.tap(hundredBtn.first);
    } else if (find.text('Rp 100.000').evaluate().isNotEmpty) {
      await tester.tap(find.text('Rp 100.000').first);
    }
    await tester.pump();
    await _capture(tester, kCash, 'screenshots/default/payment/cash/cash_tender_active_input.png');

    final kQris = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kQris,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 285000,
            canCheckStatus: true,
            qrPayload: '00020101021226680016ID.CO.QRIS.WWW0118ID1020034567890001',
            gatewayIntentId: 'gw-qris-9921',
            onCheckStatus: () {},
            onGenerateNewQr: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(tester, kQris, 'screenshots/default/payment/qris/qris_execution_waiting.png');

    final kQrisErr = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kQrisErr,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 0,
            canCheckStatus: false,
            gatewayIntentId: 'gw-qris-9921',
            errorMessage: 'QRIS intent expired before settlement webhook arrived.',
            onCheckStatus: () {},
            onGenerateNewQr: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(tester, kQrisErr, 'screenshots/default/payment/qris/qris_execution_error.png');

    final kQrisCancel = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kQrisCancel,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 285000,
            canCheckStatus: true,
            qrPayload: '00020101021226680016ID.CO.QRIS.WWW0118ID1020034567890001',
            cancelStatus: QrisCancelStatus.unconfirmed,
            onCancel: () {},
            onLeave: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kQrisCancel,
      'screenshots/default/payment/qris/qris_execution_cancel_unconfirmed.png',
    );

    final kQrisAuth = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kQrisAuth,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 300000,
            canCheckStatus: false,
            isAuthorizing: true,
            gatewayIntentId: 'gw-qris-9921',
            onCheckStatus: () {},
            onGenerateNewQr: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kQrisAuth,
      'screenshots/default/payment/qris/qris_execution_authorizing.png',
    );

    final kVa = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kVa,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 296000,
            canCheckStatus: true,
            tenderType: TenderType.virtualAccount,
            vaBank: 'BCA',
            vaNumber: '8801 8876 5357 8173',
            gatewayIntentId: 'gw-va-9921',
            onCheckStatus: () {},
            onGenerateNewQr: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kVa,
      'screenshots/default/payment/virtual_account/virtual_account_waiting.png',
    );

    final kVaErr = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kVaErr,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 0,
            canCheckStatus: false,
            tenderType: TenderType.virtualAccount,
            gatewayIntentId: 'gw-va-9921',
            errorMessage: 'Unable to generate a Virtual Account right now. Please try again.',
            onCheckStatus: () {},
            onGenerateNewQr: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kVaErr,
      'screenshots/default/payment/virtual_account/virtual_account_error.png',
    );

    final kVaAuth = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kVaAuth,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: DynamicQrisExecutionScreen(
            amountMinor: 108780,
            remainingTtlMs: 300000,
            canCheckStatus: false,
            tenderType: TenderType.virtualAccount,
            isAuthorizing: true,
            gatewayIntentId: 'gw-va-9921',
            onCheckStatus: () {},
            onGenerateNewQr: () {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kVaAuth,
      'screenshots/default/payment/virtual_account/virtual_account_authorizing.png',
    );

    final kEdc = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdc,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.waitingForCard,
            idempotencyKey: 'idem-edc-0042',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(tester, kEdc, 'screenshots/default/payment/edc_card/edc_card_waiting.png');

    final kEdcErr = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdcErr,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.cardRemovedEarly,
            idempotencyKey: 'idem-edc-0042',
            terminalErrorMessage: 'Early chip pull detected (EMV-69). Please re-insert card.',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(tester, kEdcErr, 'screenshots/default/payment/edc_card/edc_card_error.png');

    final kEdcDeclined = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdcDeclined,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.waitingForCard,
            idempotencyKey: 'idem-edc-0042',
            terminalErrorMessage: 'DECLINED: INSUFFICIENT FUNDS',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEdcDeclined,
      'screenshots/default/payment/edc_card/edc_card_declined.png',
    );

    final kEdcRead = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdcRead,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.readingChip,
            idempotencyKey: 'idem-edc-0042',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEdcRead,
      'screenshots/default/payment/edc_card/edc_card_reading_chip.png',
    );

    final kEdcAuth = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdcAuth,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.authorizing,
            idempotencyKey: 'idem-edc-0042',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEdcAuth,
      'screenshots/default/payment/edc_card/edc_card_authorizing.png',
    );

    final kEdcMulti = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdcMulti,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.multiCardCollision,
            idempotencyKey: 'idem-edc-0042',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEdcMulti,
      'screenshots/default/payment/edc_card/edc_card_multi_collision.png',
    );

    final kEdcOffline = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEdcOffline,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: EdcCardExecutionScreen(
            amountMinor: 108780,
            phase: EdcCardPhase.offlineQueued,
            idempotencyKey: 'idem-edc-0042',
            onRetryWithIdempotencyKey: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEdcOffline,
      'screenshots/default/payment/edc_card/edc_card_offline_queued.png',
    );

    final conn = _MockConnectivity();
    final connCtrl = StreamController<ConnectivityState>.broadcast();
    when(conn.currentStatus).thenAnswer((_) async => ConnectivityState.online);
    when(() => conn.statusStream).thenAnswer((_) => connCtrl.stream);
    final walSplit = _MockWalRepository();
    when(
      () => walSplit.getOfflineCapSnapshot(
        maskedCardHash: any(named: 'maskedCardHash'),
        nowMonotonicMs: any(named: 'nowMonotonicMs'),
      ),
    ).thenAnswer(
      (_) async => const OfflineCapSnapshot(
        queuedCount: 0,
        cumulativeExposureMinor: zeroIdr,
        cardAttemptsLastHour: 0,
      ),
    );
    const cartLine = CheckoutCartLine(
      id: 'l1',
      sku: 'BEV-001',
      name: 'Kopi Susu Gula Aren',
      unitPriceMinor: Money(100000, idr),
      quantity: 2,
      catalogItemId: 'c1',
    );
    final pricing = OrderPricingCalculator.calculate(
      settings: idrStoreMoney,
      subtotalMinor: const Money(200000, idr),
      discountMode: DiscountMode.none,
      hasCashTender: false,
    );
    final splitBloc =
        CheckoutStagingBloc(
          settings: idrStoreMoney,
          connectivityPort: conn,
          walRepository: walSplit,
          clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
        )..add(
          CheckoutStagingStarted(
            cartSnapshot: CheckoutCartSnapshot(
              items: const <CheckoutCartLine>[cartLine],
              pricing: pricing,
            ),
            shiftId: 'shift-001',
            operatorId: _seedCashier.id,
            isEdcConnected: true,
          ),
        );
    final kSplit = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kSplit,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: BlocProvider<CheckoutStagingBloc>.value(
              value: splitBloc,
              child: SplitTenderOrchestratorModal(onClose: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _capture(
      tester,
      kSplit,
      'screenshots/default/payment/split_payment/split_tender_default.png',
    );

    final kSplitFocused = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kSplitFocused,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: BlocProvider<CheckoutStagingBloc>.value(
              value: splitBloc,
              child: SplitTenderOrchestratorModal(onClose: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (find.byKey(const ValueKey<String>('split-add-btn')).evaluate().isNotEmpty) {
      splitBloc
        ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 100000))
        ..add(const CheckoutStagingTenderLegAdded(TenderType.qris, amountMinor: 122000));
      await tester.pumpAndSettle();
    }
    await _capture(
      tester,
      kSplitFocused,
      'screenshots/default/payment/split_payment/split_tender_focused.png',
    );
    unawaited(splitBloc.close());
    unawaited(connCtrl.close());

    final kComp = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kComp,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: const SplitCompensationScreen(
            leg1AmountMinor: 100000,
            leg1RailLabel: 'EDC Card',
            leg2DeclineReason: 'Insufficient wallet balance.',
            leg1State: PaymentLegState.compensating,
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kComp,
      'screenshots/default/payment/split_refund/split_compensation_active.png',
    );

    final kCompRev = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kCompRev,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: SplitCompensationScreen(
            leg1AmountMinor: 100000,
            leg1RailLabel: 'EDC Card',
            leg2DeclineReason: 'Insufficient wallet balance.',
            leg1State: PaymentLegState.reversed,
            onReturnToCart: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kCompRev,
      'screenshots/default/payment/split_refund/split_compensation_reversed.png',
    );

    final kCompFail = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kCompFail,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: SplitCompensationScreen(
            leg1AmountMinor: 100000,
            leg1RailLabel: 'EDC Card',
            leg2DeclineReason: 'Insufficient wallet balance.',
            leg1State: PaymentLegState.compensating,
            isCompensationFailed: true,
            onReturnToCart: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kCompFail,
      'screenshots/default/payment/split_refund/split_compensation_failed.png',
    );

    final kTimeout = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kTimeout,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: UnknownTimeoutRecoveryModal(
              orderReference: '20261201042',
              paymentMethodLabel: 'Dynamic QRIS',
              amountMinor: 108780,
              attemptNumber: 2,
              maxAttempts: 5,
              retryingInSeconds: 6,
              canForceReversalInquiry: false,
              onForceReversalInquiry: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kTimeout,
      'screenshots/default/payment/timeout_recovery/unknown_timeout_recovery.png',
    );
  });

  testWidgets('5. Receipt & Offline route captures (04A, 04B, Printer Switch, Offline Queue)', (
    tester,
  ) async {
    _setViewport(tester, _defaultSize);

    final kReceipt = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kReceipt,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: ReceiptConfirmedScreen(
            orderId: '20261201042',
            amountMinor: 108780,
            printCount: 1,
            onPrintReceipt: () {},
            onStartNewSale: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kReceipt,
      'screenshots/default/receipt/confirmed/receipt_confirmed_default.png',
    );

    const resellerRequest = ResellerBookingRequest(
      guestName: 'Dewi Lestari',
      scheduledAtMs: 1905382800000,
      scheduledTimeLabel: '21 May 2030, 09:00 WITA',
      totalMinor: Money(150000, idr),
      paymentPlan: ResellerPaymentPlan.full,
      dueNowMinor: Money(150000, idr),
    );
    for (final (path, state) in <(String, ResellerBookingState)>[
      (
        'screenshots/default/reseller/receipt/reseller_receipt_created.png',
        ResellerBookingState(
          booking: Booking(
            bookingCode: 'BK-48213',
            guestName: resellerRequest.guestName,
            totalAmountMinor: const Money(150000, idr),
            paidAmountMinor: const Money(150000, idr),
            remainingBalanceMinor: const Money(0, idr),
            status: BookingStatus.paid,
          ),
        ),
      ),
      (
        'screenshots/default/reseller/receipt/reseller_receipt_not_created.png',
        const ResellerBookingState(errorNotice: Notice(NoticeCode.resellerBookingNotCreated)),
      ),
    ]) {
      final key = GlobalKey();
      await tester.pumpWidget(
        _wrapScreen(
          boundaryKey: key,
          child: Scaffold(
            backgroundColor: PosColors.surface,
            body: ReceiptConfirmedScreen(
              orderId: '20261201043',
              amountMinor: 150000,
              printCount: 1,
              details: ResellerBookingCard(
                guestName: resellerRequest.guestName,
                scheduledTimeLabel: resellerRequest.scheduledTimeLabel,
                state: state,
                onRetry: () {},
              ),
              onPrintReceipt: () {},
              onStartNewSale: () {},
            ),
          ),
        ),
      );
      await _capture(tester, key, path);
    }

    final kReceiptIndonesian = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kReceiptIndonesian,
        theme: _indonesianTheme,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: ReceiptConfirmedScreen(
            orderId: '20261201042',
            amountMinor: 108780,
            printCount: 1,
            onPrintReceipt: () {},
            onStartNewSale: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kReceiptIndonesian,
      'screenshots/default/receipt/confirmed/receipt_confirmed_indonesian.png',
    );

    final kFault = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kFault,
        child: Scaffold(
          backgroundColor: PosColors.surfaceSubtle,
          body: PrinterFaultRecoveryCard(
            faultCode: PrinterFaultCode.paperOut,
            onRetryPrint: () {},
            onSwitchPrinter: () {},
            onQueueForLater: () {},
            onStartNewSale: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kFault,
      'screenshots/default/receipt/printer/printer_fault_recovery.png',
    );

    final kSwitch = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kSwitch,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: PrinterSwitchModal(
              printers: const <PrinterDeviceInfo>[
                PrinterDeviceInfo(
                  id: 'prn-1',
                  name: 'Epson TM-T82III (Bar)',
                  isConnected: true,
                  hasPaper: false,
                  isActive: true,
                ),
                PrinterDeviceInfo(
                  id: 'prn-2',
                  name: 'Star TSP143III (Kitchen)',
                  isConnected: true,
                  hasPaper: true,
                ),
                PrinterDeviceInfo(
                  id: 'prn-3',
                  name: 'Sunmi NT310 (Patio)',
                  isConnected: false,
                  hasPaper: true,
                ),
              ],
              onSelectAndReprint: (_) {},
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(tester, kSwitch, 'screenshots/default/receipt/printer/printer_switch_modal.png');

    final kOffline = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kOffline,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: OfflineQueueModal(
              queuedCount: 3,
              aggregateExposureMinor: 425000,
              declinedCount: 1,
              isOnline: true,
              onSyncNow: () {},
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kOffline,
      'screenshots/default/receipt/offline_queue/offline_queue_modal.png',
    );
  });

  testWidgets('6. Supervisor Console route captures (05A-05D, Detail Drawer, Keyboard Open)', (
    tester,
  ) async {
    _setViewport(tester, _defaultSize);

    const exceptions = <ExceptionDeskItem>[
      ExceptionDeskItem(
        exceptionId: 'exc-01',
        exceptionType: 'LATE_WEBHOOK_CAPTURE',
        orderId: '20261201038',
        summary: 'QRIS payment notice arrived 15s after expiry',
        amountMinor: 145000,
        targetOrderAlreadyPaid: false,
      ),
      ExceptionDeskItem(
        exceptionId: 'exc-02',
        exceptionType: 'STUCK_COMPENSATION',
        orderId: '20261201039',
        summary: 'Second payment declined; refund of first payment pending confirmation',
        amountMinor: 210000,
        targetOrderAlreadyPaid: true,
      ),
    ];

    const history = <TransactionHistoryEntry>[
      TransactionHistoryEntry(
        orderId: '20261201042',
        rrn: 'RRN-261227-0042',
        authCode: 'AUTH92',
        maskedPan: '4532 •••• •••• 1188',
        paymentMethod: PaymentMethodKind.edcCard,
        status: TransactionStatus.settled,
        amountMinor: 108780,
        timestampLabel: '14:22',
      ),
      TransactionHistoryEntry(
        orderId: '20261201041',
        rrn: 'QR-9921-4410',
        authCode: 'QRIS81',
        maskedPan: '-',
        paymentMethod: PaymentMethodKind.qris,
        status: TransactionStatus.partiallyRefunded,
        amountMinor: 225000,
        timestampLabel: '13:55',
      ),
      TransactionHistoryEntry(
        orderId: '20261201040',
        rrn: '-',
        authCode: '-',
        maskedPan: '-',
        paymentMethod: PaymentMethodKind.cash,
        status: TransactionStatus.settled,
        amountMinor: 56000,
        timestampLabel: '13:18',
      ),
    ];

    final kExc = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kExc,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: exceptions.length,
            activeTab: SupervisorTab.exceptions,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: OperationalExceptionDesk(
              items: exceptions,
              onRequestSupervisorAction: (_) {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kExc,
      'screenshots/default/supervisor/exceptions/supervisor_exceptions_default.png',
    );

    final kExcEmpty = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kExcEmpty,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: 0,
            activeTab: SupervisorTab.exceptions,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: OperationalExceptionDesk(
              items: const <ExceptionDeskItem>[],
              onRequestSupervisorAction: (_) {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kExcEmpty,
      'screenshots/default/supervisor/exceptions/supervisor_exceptions_empty.png',
    );

    final kHist = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kHist,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: exceptions.length,
            activeTab: SupervisorTab.historyReversals,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: TransactionHistoryView(
              entries: history,
              searchQuery: '',
              selectedStatus: null,
              onSearchChanged: (_) {},
              onStatusSelected: (_) {},
              onSelectEntry: (_) {},
              onOpenReceiptQrScan: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kHist,
      'screenshots/default/supervisor/transactions/supervisor_history_default.png',
    );

    final kHistEmpty = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kHistEmpty,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: 0,
            activeTab: SupervisorTab.historyReversals,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: TransactionHistoryView(
              entries: const <TransactionHistoryEntry>[],
              searchQuery: '',
              selectedStatus: null,
              onSearchChanged: (_) {},
              onStatusSelected: (_) {},
              onSelectEntry: (_) {},
              onOpenReceiptQrScan: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kHistEmpty,
      'screenshots/default/supervisor/transactions/supervisor_history_empty.png',
    );

    final kHistKb = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kHistKb,
        keyboardHeight: _keyboardHeight,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: exceptions.length,
            activeTab: SupervisorTab.historyReversals,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: TransactionHistoryView(
              entries: history,
              searchQuery: '2026120104',
              selectedStatus: null,
              onSearchChanged: (_) {},
              onStatusSelected: (_) {},
              onSelectEntry: (_) {},
              onOpenReceiptQrScan: () {},
            ),
          ),
        ),
      ),
    );
    final histSearch = find.byType(TextFormField);
    if (histSearch.evaluate().isNotEmpty) {
      await tester.tap(histSearch.first);
    }
    await _capture(
      tester,
      kHistKb,
      'screenshots/default/supervisor/transactions/supervisor_history_keyboard_open.png',
      keyboardHeight: _keyboardHeight,
    );

    final kDetail = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kDetail,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: PosSlideOverDrawer(
            title: 'Transaction Details',
            onClose: () {},
            child: TransactionDetailDrawer(
              orderId: '20261201042',
              status: TransactionStatus.settled,
              operatorId: 'op-cashier-01',
              operatorName: 'Ayu P.',
              timestampLabel: '27 Dec 2026 · 14:22',
              paymentMethod: PaymentMethodKind.edcCard,
              maskedPan: '4532 •••• •••• 1188',
              rrn: 'RRN-261227-0042',
              authCode: 'AUTH92',
              tid: 'AGT-9942',
              originalMinor: 108780,
              refundedMinor: 0,
              availableMinor: 108780,
              batchOpen: true,
              isEmbeddedInDrawer: true,
              ledgerLines: const <CoaLedgerLine>[
                CoaLedgerLine(
                  accountCode: '1102',
                  accountName: 'Merchant Clearing',
                  debitMinor: 108780,
                  creditMinor: 0,
                ),
                CoaLedgerLine(
                  accountCode: '4100',
                  accountName: 'Gross Sales',
                  debitMinor: 0,
                  creditMinor: 98000,
                ),
                CoaLedgerLine(
                  accountCode: '2200',
                  accountName: 'VAT Output Tax',
                  debitMinor: 0,
                  creditMinor: 10780,
                ),
              ],
              onTriggerReversal: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kDetail,
      'screenshots/default/supervisor/transactions/transaction_detail_drawer.png',
    );

    final kVoidCard = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kVoidCard,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: PosModalSheet(
            isBlocking: true,
            maxWidth: 520,
            title: 'Use the Card Terminal',
            child: ReversalCardReferenceForm(
              part: ReversalPart(
                amount: const Money(108780, idr),
                leg: PaymentLeg(
                  id: 'leg-edcCard',
                  orderId: '20261201042',
                  legIndex: 0,
                  idempotencyKey: 'pay-edcCard',
                  tenderType: TenderType.edcCard,
                  amountMinor: const Money(108780, idr),
                  maskedPan: '4532 •••• •••• 1188',
                  fsmState: PaymentLegState.paid,
                  fsmRank: PaymentLegState.paid.rank,
                  serverEventSeq: 1,
                  createdAtServerMs: 1735000000000,
                  updatedAtServerMs: 1735000000000,
                ),
              ),
              isVoid: true,
              isReferenceMissing: false,
              onSubmitted: (_) {},
              onCancelled: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kVoidCard,
      'screenshots/default/supervisor/transactions/transaction_void_card_reference.png',
    );

    final kVoidDone = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kVoidDone,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: PosModalSheet(
            isBlocking: true,
            maxWidth: 520,
            title: 'Void Transaction',
            child: ReversalResult(
              outcome: ReversalOutcome(
                returned: <ReversalPart>[
                  ReversalPart(
                    amount: const Money(58780, idr),
                    leg: PaymentLeg(
                      id: 'leg-edcCard',
                      orderId: '20261201042',
                      legIndex: 0,
                      idempotencyKey: 'pay-edcCard',
                      tenderType: TenderType.edcCard,
                      amountMinor: const Money(58780, idr),
                      fsmState: PaymentLegState.paid,
                      fsmRank: PaymentLegState.paid.rank,
                      serverEventSeq: 1,
                      createdAtServerMs: 1735000000000,
                      updatedAtServerMs: 1735000000000,
                    ),
                  ),
                  ReversalPart(
                    amount: const Money(50000, idr),
                    leg: PaymentLeg(
                      id: 'leg-cash',
                      orderId: '20261201042',
                      legIndex: 0,
                      idempotencyKey: 'pay-cash',
                      tenderType: TenderType.cash,
                      amountMinor: const Money(50000, idr),
                      fsmState: PaymentLegState.paid,
                      fsmRank: PaymentLegState.paid.rank,
                      serverEventSeq: 1,
                      createdAtServerMs: 1735000000000,
                      updatedAtServerMs: 1735000000000,
                    ),
                  ),
                ],
              ),
              isVoid: true,
              onDone: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kVoidDone,
      'screenshots/default/supervisor/transactions/transaction_void_result.png',
    );

    final kRefundUnsure = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kRefundUnsure,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: PosModalSheet(
            isBlocking: true,
            maxWidth: 520,
            title: 'Issue Refund',
            child: ReversalResult(
              outcome: const ReversalOutcome(problem: ReversalProblem.bankUnconfirmed),
              isVoid: false,
              onDone: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kRefundUnsure,
      'screenshots/default/supervisor/transactions/transaction_refund_unconfirmed.png',
    );

    final kEodBal = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEodBal,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: 0,
            activeTab: SupervisorTab.endOfDay,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: EndOfDayReconciliationView(
              batchNumber: 12,
              totals: endOfDayTotals(
                openingFloatMinor: 1000000,
                cardMinor: 1200000,
                digitalMinor: 400000,
                cashMinor: 850000,
                terminalCardMinor: 1200000,
                bankCardMinor: 1200000,
                bankDigitalMinor: 400000,
              ),
              countedCash: const Money(1850000, idr),
              openExceptionCount: 0,
              onCountCash: () {},
              onCheckTotalsAgain: () {},
              onCheckPayments: () {},
              onSettleBatch: (_) {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEodBal,
      'screenshots/default/supervisor/end_of_day/supervisor_eod_balanced.png',
    );

    final kEodVar = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kEodVar,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: SupervisorConsoleScreen(
            batchNumber: 12,
            batchSettled: false,
            openExceptionCount: 0,
            activeTab: SupervisorTab.endOfDay,
            onSelectTab: (_) {},
            onBackToRegister: () {},
            tabContent: EndOfDayReconciliationView(
              batchNumber: 12,
              totals: endOfDayTotals(
                openingFloatMinor: 1000000,
                cardMinor: 1200000,
                digitalMinor: 400000,
                cashMinor: 850000,
                terminalCardMinor: 1055000,
                bankCardMinor: 1200000,
                bankDigitalMinor: 400000,
              ),
              countedCash: const Money(1800000, idr),
              openExceptionCount: 0,
              onCountCash: () {},
              onCheckTotalsAgain: () {},
              onCheckPayments: () {},
              onSettleBatch: (_) {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kEodVar,
      'screenshots/default/supervisor/end_of_day/supervisor_eod_variance.png',
    );
  });

  testWidgets('7. Chaos Console route captures (06A & 06B)', (tester) async {
    _setViewport(tester, _defaultSize);

    final kChaos = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kChaos,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: StagingChaosCockpitScreen(
            armedFaults: const <String>{'Charge Timeout', 'Jam Printer Post-Approval'},
            fsmLogLines: const <String>[
              '[STAGING] Chaos Cockpit ready.',
              'ARMED: chargeTimeoutUnknownOutcome',
              'ARMED: jamPrinterPostApproval',
            ],
            onBackToRegister: () {},
            onToggleFault: (_, {required armed}) {},
            onClearAllFaults: () {},
            onResetSandboxDb: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kChaos,
      'screenshots/default/chaos_console/cockpit/chaos_cockpit_default.png',
    );

    final kLedger = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kLedger,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: LedgerLiveViewer(
            ledgerHeadSequence: 104,
            rows: const <LiveLedgerRow>[
              LiveLedgerRow(
                sequence: 102,
                accountCode: '1102',
                accountName: 'Merchant Clearing',
                debitMinor: 108780,
                creditMinor: 0,
                entryHashPrefix: 'a8f31c90',
              ),
              LiveLedgerRow(
                sequence: 103,
                accountCode: '4100',
                accountName: 'Gross Sales',
                debitMinor: 0,
                creditMinor: 98000,
                entryHashPrefix: 'b7e24d11',
              ),
              LiveLedgerRow(
                sequence: 104,
                accountCode: '2200',
                accountName: 'VAT Output Tax',
                debitMinor: 0,
                creditMinor: 10780,
                entryHashPrefix: 'c9d40e55',
              ),
            ],
            onBackToRegister: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kLedger,
      'screenshots/default/chaos_console/ledger/ledger_live_viewer_default.png',
    );

    final kLedgerEmpty = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kLedgerEmpty,
        child: Scaffold(
          backgroundColor: PosColors.surface,
          body: LedgerLiveViewer(
            ledgerHeadSequence: 0,
            rows: const <LiveLedgerRow>[],
            onBackToRegister: () {},
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kLedgerEmpty,
      'screenshots/default/chaos_console/ledger/ledger_live_viewer_empty.png',
    );
  });

  testWidgets('8. Self-Checkout', (tester) async {
    _setViewport(tester, _defaultSize);

    final wal = _MockWalRepository();
    when(wal.getActiveCatalogCategories).thenAnswer(
      (_) async => const <CatalogItemCategory>[
        CatalogItemCategory(id: 'cat-bev', name: 'Beverages'),
        CatalogItemCategory(id: 'cat-pst', name: 'Pastries'),
        CatalogItemCategory(id: 'cat-mrc', name: 'Beans & Merch'),
      ],
    );
    when(wal.getActiveCatalogItems).thenAnswer((_) async => _seedCatalog);
    final heldRepo = _FakeHeldOrderRepo();
    final catalogBloc = CatalogBloc(walRepository: wal)..add(const CatalogLoadRequested());
    final cartBloc =
        CartBloc(
            settings: idrStoreMoney,
            heldOrderDao: heldRepo,
            clock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
            shiftId: 'shift-001',
            operatorId: _seedCashier.id,
          )
          ..add(const CartStarted())
          ..add(CartItemAdded(_seedCatalog[0]))
          ..add(CartItemAdded(_seedCatalog[1]));

    final kSelfCheckout = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kSelfCheckout,
        child: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalogBloc),
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<CustomAmountKeypadBloc>(create: (_) => CustomAmountKeypadBloc()),
          ],
          child: RegisterScreen(
            storeName: 'Dummy Store',
            registerLabel: 'Kiosk 01',
            cashierShortName: 'Self-Checkout',
            orderNumber: '20261201042',
            accessMode: AccessMode.selfCheckout,
            onRequestAssistance: () {},
            onStaffLogin: () {},
            onScanBarcode: () {},
            onTaxInfoPressed: () {},
            onHoldOrder: () {},
            onSplitPayment: () {},
            onCharge: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _capture(
      tester,
      kSelfCheckout,
      'screenshots/default/self_checkout/register/self_checkout_register_default.png',
    );
    addTearDown(() async {
      await cartBloc.close();
      await catalogBloc.close();
      await heldRepo.dispose();
    });

    final kAssistDefault = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kAssistDefault,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: SelfCheckoutAssistanceModal(
              onRequestHelp: (_) {},
              onAttendantUnlock: () {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kAssistDefault,
      'screenshots/default/self_checkout/assistance/self_checkout_assistance_default.png',
    );

    final kAssistSent = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kAssistSent,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: Center(
            child: SelfCheckoutAssistanceModal(
              initialRequested: true,
              onRequestHelp: (_) {},
              onAttendantUnlock: () {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kAssistSent,
      'screenshots/default/self_checkout/assistance/self_checkout_assistance_requested.png',
    );

    final scLockoutCubit = PinLockoutBloc(
      currency: idr,
      dualClock: FakeDualClock(initialMonotonicMs: 1000, initialServerSyncedMs: 1735000005000),
      walRepository: wal,
      terminalId: 'AGT-9942',
      overrideSigningSecret: 'secret',
    );
    final scElevCubit = SupervisorElevationBloc(
      operators: <Operator>[_seedSupervisor],
      allowedReasonCodes: const <StructuredReasonCode>[],
      lockoutBloc: scLockoutCubit,
    );
    final kScUnlock = GlobalKey();
    await tester.pumpWidget(
      _wrapScreen(
        boundaryKey: kScUnlock,
        child: Scaffold(
          backgroundColor: PosColors.scrim,
          body: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<SupervisorElevationBloc>.value(value: scElevCubit),
              BlocProvider<PinLockoutBloc>.value(value: scLockoutCubit),
            ],
            child: SupervisorElevationModal(
              title: 'Attendant Assistance Needed',
              actionSummary: 'Enter a Supervisor PIN to unlock staff controls.',
              terminalId: 'AGT-9942',
              onScanSupervisorOverrideQr: () {},
            ),
          ),
        ),
      ),
    );
    await _capture(
      tester,
      kScUnlock,
      'screenshots/default/self_checkout/staff_unlock/self_checkout_staff_unlock_details.png',
    );
    final scContinueBtn = find.byKey(const ValueKey<String>('supervisor-continue-pin-btn'));
    if (scContinueBtn.evaluate().isNotEmpty) {
      await tester.tap(scContinueBtn);
      await tester.pumpAndSettle();
    }
    await _capture(
      tester,
      kScUnlock,
      'screenshots/default/self_checkout/staff_unlock/self_checkout_staff_unlock_pin.png',
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    unawaited(scElevCubit.close());
    unawaited(scLockoutCubit.close());
  });
}
