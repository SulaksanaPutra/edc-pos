import 'dart:io';

import 'lib/gate_utils.dart';

/// Adversarial Self-Test proving EVERY Tier 1 static verifier catches synthetic
/// violations AND passes clean/edge-case valid code (zero silent gate rot).
Future<void> main() async {
  final repoRoot = normalizePath(Directory.current.path);
  final tmp = Directory('$repoRoot/.tmp_self_test');
  if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  tmp.createSync(recursive: true);

  var passed = 0;
  var failed = 0;

  Future<void> runCase({
    required String name,
    required String verifier,
    required Map<String, String> files,
    required bool expectPass,
  }) async {
    final caseDir = Directory('${tmp.path}/case_${passed + failed}');
    caseDir.createSync(recursive: true);
    for (final entry in files.entries) {
      final f = File('${caseDir.path}/${entry.key}');
      f.parent.createSync(recursive: true);
      f.writeAsStringSync(entry.value);
    }

    final res = await Process.run(Platform.resolvedExecutable, [
      'run',
      '$repoRoot/$verifier',
      '--root=${caseDir.path}',
    ], workingDirectory: repoRoot);
    final didPass = res.exitCode == 0;
    if (didPass == expectPass) {
      passed++;
      stdout.writeln('  [OK] $name');
    } else {
      failed++;
      final expected = expectPass ? 'PASS' : 'FAIL';
      stderr.writeln('  [MISMATCH] $name (expected $expected, got exit=${res.exitCode})');
      stderr.writeln('    stderr: ${res.stderr}');
    }
  }

  try {
    // TOK-01: Hardcoded color vs Colors.transparent + commented hex
    await runCase(
      name: 'TOK-01 rejects hardcoded Color(0xFF0071E3) in feature screen',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_colors.dart',
      files: {
        'lib/features/pos_register/presentation/screens/'
                'pos_register_screen.dart':
            'final c = Color(0xFF0071E3);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-01 allows Colors.transparent and commented hex',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_colors.dart',
      files: {
        'lib/features/pos_register/presentation/screens/'
                'pos_register_screen.dart':
            '// Color(0xFF0071E3)\nfinal c = Colors.transparent;',
      },
      expectPass: true,
    );

    // TOK-03: Zero raw fontSize: outside tokens.dart
    await runCase(
      name: 'TOK-03 rejects raw fontSize: in TextStyle and copyWith outside tokens.dart',
      verifier: 'verifications/tier1/tokens/verify_typography_tokens.dart',
      files: {
        'lib/core/ui/primitives/a.dart': 'final s = PosTypography.labelSm.copyWith(fontSize: 11);',
        'lib/features/pos_register/presentation/widgets/b.dart':
            'final s = const TextStyle(fontSize: 18);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-03 allows PosTypography tokens and fontSize inside tokens.dart',
      verifier: 'verifications/tier1/tokens/verify_typography_tokens.dart',
      files: {
        'lib/core/theme/tokens.dart': 'final s = const TextStyle(fontSize: 11);',
        'lib/core/ui/primitives/a.dart': 'final s = PosTypography.overline;',
      },
      expectPass: true,
    );

    // TOK-07: Em-dash & USD vs Dart string interpolation
    await runCase(
      name: 'TOK-07 rejects em-dash and literal USD',
      verifier: 'verifications/tier1/tokens/verify_copy_hygiene.dart',
      files: {
        'lib/features/pos_register/presentation/screens/'
                'pos_register_screen.dart':
            r"final s = 'Total — \$12.50';",
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-07 allows Dart string interpolation \$orderId',
      verifier: 'verifications/tier1/tokens/verify_copy_hygiene.dart',
      files: {
        'lib/features/pos_register/presentation/screens/'
                'pos_register_screen.dart':
            r"final s = 'Order #$orderId · Ready';",
      },
      expectPass: true,
    );

    // FIN-01: double totalAmount vs double taxRate
    await runCase(
      name: 'FIN-01 rejects double totalAmount',
      verifier: 'verifications/tier1/financial/verify_no_float_money.dart',
      files: {'lib/domain/entities/order.dart': 'class Order { final double totalAmount = 0; }'},
      expectPass: false,
    );
    await runCase(
      name: 'FIN-01 allows int totalAmountMinor and double taxRate',
      verifier: 'verifications/tier1/financial/verify_no_float_money.dart',
      files: {
        'lib/domain/entities/order.dart':
            'class Order { final int totalAmountMinor = 0; '
            'final double taxRate = 0.11; }',
      },
      expectPass: true,
    );

    // FIN-06: DateTime.now() in FSM
    await runCase(
      name: 'FIN-06 rejects DateTime.now() in lib/domain/fsm/',
      verifier: 'verifications/tier1/financial/verify_dual_clock_usage.dart',
      files: {'lib/domain/fsm/payment_leg_fsm.dart': 'final t = DateTime.now();'},
      expectPass: false,
    );

    // SEC-01: Transitive import of chaos_console from main_production.dart
    await runCase(
      name:
          'SEC-01 catches transitive chaos_console import from '
          'main_production.dart',
      verifier: 'verifications/tier1/security/verify_prod_chaos_stripped.dart',
      files: {
        'lib/main_production.dart': "import 'core/di/service_locator.dart';",
        'lib/core/di/service_locator.dart':
            "import '../../features/chaos_console/presentation/screens/"
            "chaos_screen.dart';",
        'lib/features/chaos_console/presentation/screens/chaos_screen.dart': 'class ChaosScreen {}',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'SEC-01 catches transitive sandbox_*.dart import from '
          'main_production.dart',
      verifier: 'verifications/tier1/security/verify_prod_chaos_stripped.dart',
      files: {
        'lib/main_production.dart': "import 'core/di/service_locator.dart';",
        'lib/core/di/service_locator.dart':
            "import '../../adapters/gateway/sandbox_payment_adapter.dart';",
        'lib/adapters/gateway/sandbox_payment_adapter.dart': 'class SandboxPaymentAdapter {}',
      },
      expectPass: false,
    );

    // SEC-04: Unjustified // ignore: vs ticketed ignore
    await runCase(
      name: 'SEC-04 rejects bare // ignore:',
      verifier: 'verifications/tier1/security/verify_suppression_gate.dart',
      files: {'lib/app.dart': '// ignore: unused_local_variable\nfinal x = 1;'},
      expectPass: false,
    );
    await runCase(
      name: 'SEC-04 allows ticketed // ignore:',
      verifier: 'verifications/tier1/security/verify_suppression_gate.dart',
      files: {
        'lib/app.dart':
            '// ignore: unused_local_variable // # ticket: POS-104\n'
            'final x = 1;',
      },
      expectPass: true,
    );

    // SEC-06: Dead control callback
    await runCase(
      name: 'SEC-06 rejects empty onPressed: () {}',
      verifier: 'verifications/tier1/security/verify_control_route_coverage.dart',
      files: {
        'lib/features/pos_register/presentation/screens/'
                'pos_register_screen.dart':
            'final b = Button(onPressed: () {});',
      },
      expectPass: false,
    );

    // ARCH-01: Circular import
    await runCase(
      name: 'ARCH-01 catches circular import cycle',
      verifier: 'verifications/tier1/arch/verify_layer_boundaries.dart',
      files: {'lib/domain/a.dart': "import 'b.dart';", 'lib/domain/b.dart': "import 'a.dart';"},
      expectPass: false,
    );

    // ARCH-07: Domain financial service suffix enforcement
    await runCase(
      name: 'ARCH-07 rejects pos_invariants.dart in lib/domain/financial/',
      verifier: 'verifications/tier1/arch/verify_file_naming.dart',
      files: {'lib/domain/financial/pos_invariants.dart': 'abstract final class PosInvariants {}'},
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-07 allows calculator and rounding in lib/domain/financial/',
      verifier: 'verifications/tier1/arch/verify_file_naming.dart',
      files: {
        'lib/domain/financial/order_pricing_calculator.dart': 'class OrderPricingCalculator {}',
        'lib/domain/financial/idr_rounding.dart': 'class IdrRounding {}',
      },
      expectPass: true,
    );

    // ARCH-09: Repository taxonomy, duplicate domain types, and port contracts
    await runCase(
      name: 'ARCH-09 rejects disallowed lib/app/ and root dart file',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {'lib/app/app.dart': 'class App {}', 'lib/helper.dart': 'void h() {}'},
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 rejects disallowed feature slice subdirs and adapter folder',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/features/pos_register/bloc/pos_bloc.dart': 'class PosBloc {}',
        'lib/features/pos_register/presentation/modals/pay_modal.dart': 'class PayModal {}',
        'lib/adapters/hal/edc_hal_adapter.dart': 'class EdcHalAdapter {}',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 rejects duplicate public type across lib/domain/',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/domain/enums/discount_mode.dart': 'enum DiscountMode { percent, fixed }',
        'lib/domain/entities/order.dart': 'enum DiscountMode { flat, rate }',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'ARCH-09 rejects port without abstract interface or with concrete '
          'Adapter class',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/ports/payment_gateway_port.dart':
            'abstract interface class PaymentGatewayPort {}\n'
            'class FakePaymentAdapter implements PaymentGatewayPort {}',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 passes clean taxonomy with DTOs alongside abstract port',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/main_production.dart': 'void main() {}',
        'lib/domain/enums/discount_mode.dart': 'enum DiscountMode { percent, fixed }',
        'lib/domain/entities/order.dart': 'class Order {}',
        'lib/ports/payment_gateway_port.dart':
            'class GatewayPaymentRequest { const GatewayPaymentRequest(); }\n'
            'abstract interface class PaymentGatewayPort {}',
        'lib/adapters/gateway/http_payment_adapter.dart': 'class HttpPaymentAdapter {}',
        'lib/core/time/dual_clock.dart': 'class DualClock {}',
        'lib/features/pos_register/presentation/screens/'
                'pos_register_screen.dart':
            'class PosRegisterScreen {}',
      },
      expectPass: true,
    );

    // DB-02: External I/O before WAL write
    await runCase(
      name: 'DB-02 catches EDC I/O before WAL persistence',
      verifier: 'verifications/tier1/db/verify_wal_before_io.dart',
      files: {
        'lib/domain/usecases/checkout_saga_coordinator.dart': '''
Future<void> run() async {
  await edcDriver.requestPayment();
  await walRepository.insertLeg();
}
''',
      },
      expectPass: false,
    );

    // DB-06: FK-safe SQLite upserts (no INSERT OR REPLACE)
    await runCase(
      name: 'DB-06 rejects INSERT OR REPLACE in database DAOs',
      verifier: 'verifications/tier1/db/verify_no_insert_or_replace.dart',
      files: {
        'lib/adapters/database/daos/master_data_dao.dart':
            "const sql = 'INSERT OR REPLACE INTO terminal_configs (terminal_id) VALUES (?)';",
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-06 allows ON CONFLICT DO UPDATE SET upserts in database DAOs',
      verifier: 'verifications/tier1/db/verify_no_insert_or_replace.dart',
      files: {
        'lib/adapters/database/daos/master_data_dao.dart':
            "const sql = 'INSERT INTO terminal_configs (terminal_id) VALUES (?) "
            "ON CONFLICT(terminal_id) DO UPDATE SET terminal_id = excluded.terminal_id';",
      },
      expectPass: true,
    );

    // STY-02: Zero double/num in lib/domain/
    await runCase(
      name: 'STY-02 rejects any double in lib/domain/ even with generic name x',
      verifier: 'verifications/tier1/style/verify_zero_double_domain.dart',
      files: {'lib/domain/usecases/calc.dart': 'double x = 100.0;'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-02 allows int basis points in lib/domain/',
      verifier: 'verifications/tier1/style/verify_zero_double_domain.dart',
      files: {'lib/domain/usecases/calc.dart': 'const int ppnBps = 1100;'},
      expectPass: true,
    );

    // STY-03: Mutable fields vs Equatable get props & copyWith named params
    await runCase(
      name: 'STY-03 rejects mutable non-final fields in *_state.dart',
      verifier: 'verifications/tier1/style/verify_strict_immutability.dart',
      files: {
        'lib/features/pos_register/presentation/bloc/cart_state.dart': '''
class CartState {
  int count = 0;
  String? label;
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'STY-03 allows Equatable get props and copyWith named parameter '
          'defaults',
      verifier: 'verifications/tier1/style/verify_strict_immutability.dart',
      files: {
        'lib/features/pos_register/presentation/bloc/cart_state.dart': '''
class CartState {
  const CartState({this.errorMessage});
  final String? errorMessage;

  CartState copyWith({
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CartState(
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  List<Object?> get props => <Object?>[errorMessage];
}
''',
      },
      expectPass: true,
    );

    // STY-06: Exhaustive switch (no default:)
    await runCase(
      name: 'STY-06 rejects switch default: branch',
      verifier: 'verifications/tier1/style/verify_exhaustive_switch.dart',
      files: {'lib/domain/fsm/state.dart': 'void f(int x) { switch (x) { default: break; } }'},
      expectPass: false,
    );

    // STY-07: Zero late & bang operator (while allowing != and string "Ready!")
    await runCase(
      name: 'STY-07 rejects late and ! bang operator',
      verifier: 'verifications/tier1/style/verify_no_late_or_bang.dart',
      files: {'lib/domain/entities/x.dart': 'late int a; int b(int? v) => v!;'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-07 allows != and exclamation inside string literals',
      verifier: 'verifications/tier1/style/verify_no_late_or_bang.dart',
      files: {
        'lib/features/pos_register/presentation/screens/a_screen.dart':
            "final ok = a != b; final msg = 'Paid!';",
      },
      expectPass: true,
    );

    // UI-09: Shared input field primitive enforcement
    await runCase(
      name: 'UI-09 rejects raw TextField and TextFormField outside primitives',
      verifier: 'verifications/tier1/ui/verify_input_field_primitives.dart',
      files: {'lib/features/pos_register/presentation/widgets/a.dart': 'final w = TextField();'},
      expectPass: false,
    );
    await runCase(
      name: 'UI-09 allows PosTextField in features and TextField inside primitives',
      verifier: 'verifications/tier1/ui/verify_input_field_primitives.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart': 'final w = PosTextField();',
        'lib/core/ui/primitives/pos_text_field.dart': 'final w = TextField();',
      },
      expectPass: true,
    );

    // UI-10: Rounded outline icons (LucideIcons) enforcement
    await runCase(
      name: 'UI-10 rejects Material Icons.* and CupertinoIcons.* in lib/',
      verifier: 'verifications/tier1/ui/verify_rounded_outline_icons.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart': 'final i = Icon(Icons.close);',
        'lib/features/pos_register/presentation/widgets/b.dart':
            'final i = Icon(CupertinoIcons.add);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-10 allows LucideIcons.* in lib/',
      verifier: 'verifications/tier1/ui/verify_rounded_outline_icons.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart': 'final i = Icon(LucideIcons.x);',
      },
      expectPass: true,
    );

    // UI-12: Shared primitive & overlay layout composition
    await runCase(
      name: 'UI-12 rejects raw showDialog/AlertDialog in lib/core/routing/',
      verifier: 'verifications/tier1/ui/verify_layout_composition.dart',
      files: {
        'lib/core/routing/app_route_hosts.dart':
            'Future<void> open(context) => showDialog(context: context, builder: (_) => AlertDialog());',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'UI-12 rejects raw Dialog/showDialog/showModalBottomSheet, OutlinedButton, ListTile, Scaffold, and hand-rolled pill BoxDecoration',
      verifier: 'verifications/tier1/ui/verify_layout_composition.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final d = Dialog(child: OutlinedButton(onPressed: null, child: ListTile()));',
        'lib/features/pos_register/presentation/screens/b.dart':
            'Widget build(context) { showDialog(context: context, builder: (_) => Scaffold()); '
            'return DecoratedBox(decoration: BoxDecoration(borderRadius: Radii.pillRadius)); }',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'UI-12 allows ResponsiveScaffold, ModalSheet.show, SecondaryButton, KeyValueRow, StatusPill, and InkWell pillRadius',
      verifier: 'verifications/tier1/ui/verify_layout_composition.dart',
      files: {
        'lib/features/pos_register/presentation/screens/a.dart':
            'Widget build(context) => ResponsiveScaffold(body: Column(children: ['
            'SecondaryButton(label: "Back", onPressed: null),'
            'KeyValueRow(label: "Total", trailing: StatusPill(label: "Ready")),'
            'InkWell(borderRadius: Radii.pillRadius, child: CountBadge(label: "1")),'
            ']));',
      },
      expectPass: true,
    );

    // UI-13: Systemic screen & modal composition discipline
    await runCase(
      name:
          'UI-13 rejects breakpoint offsets, double-nested ModalSheet, and redundant SingleChildScrollView inside ModalSheet',
      verifier: 'verifications/tier1/ui/verify_screen_composition_rules.dart',
      files: {
        'lib/features/supervisor_console/presentation/widgets/a.dart':
            'final isTablet = constraints.maxWidth >= Spacing.tabletBreakpoint - 64;',
        'lib/features/boot_shift/presentation/widgets/b.dart':
            'Future<void> show(context) => ModalSheet.show(context: context, child: B());\n'
            'Widget build(context) => ModalSheet(child: SingleChildScrollView(child: Column()));',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-13 allows standard breakpoint checks and clean single-shell ModalSheet',
      verifier: 'verifications/tier1/ui/verify_screen_composition_rules.dart',
      files: {
        'lib/features/supervisor_console/presentation/widgets/a.dart':
            'final isTablet = ResponsiveScaffold.isTabletWidth(constraints.maxWidth);',
        'lib/features/boot_shift/presentation/widgets/b.dart':
            'Widget build(context) => ModalSheet(title: "Health", child: Column());',
      },
      expectPass: true,
    );

    // UI-14: EmptyState placement and vertical centering consistency
    await runCase(
      name:
          'UI-14 rejects EmptyState in SlideOverDrawer without fillViewport, min-height Column wrapper, or SingleChildScrollView',
      verifier: 'verifications/tier1/ui/verify_empty_state_consistency.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'Widget build(context) => SlideOverDrawer(child: Column(mainAxisSize: MainAxisSize.min, children: [EmptyState()]));',
        'lib/features/pos_register/presentation/widgets/b.dart':
            'Widget build(context) => SingleChildScrollView(child: EmptyState());',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-14 allows EmptyState directly inside SlideOverDrawer with fillViewport',
      verifier: 'verifications/tier1/ui/verify_empty_state_consistency.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'Widget build(context) => SlideOverDrawer(fillViewport: isEmpty, child: isEmpty ? EmptyState() : ListView());',
        'lib/features/pos_register/presentation/widgets/b.dart':
            'Widget build(context) => Expanded(child: EmptyState());',
      },
      expectPass: true,
    );

    // ARCH-09: test/ top-level taxonomy allowlist
    await runCase(
      name: 'ARCH-09 rejects unauthorized top-level directory in test/ (e.g. test/fakes/)',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/main.dart': 'void main() {}',
        'test/fakes/fake_booking_port.dart': 'class FakeBookingPort {}',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 allows standard test/ directories (unit, widget, features)',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {'lib/main.dart': 'void main() {}', 'test/unit/sample_test.dart': 'void main() {}'},
      expectPass: true,
    );

    // ARCH-09: test/ top-level taxonomy allowlist
    await runCase(
      name: 'ARCH-09 rejects unauthorized top-level directory in test/ (e.g. test/fakes/)',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/main.dart': 'void main() {}',
        'test/fakes/fake_booking_port.dart': 'class FakeBookingPort {}',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 allows standard test/ directories (unit, widget, features)',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {'lib/main.dart': 'void main() {}', 'test/unit/sample_test.dart': 'void main() {}'},
      expectPass: true,
    );

    // SEC-05: No hardcoded domain fixtures in production adapters
    await runCase(
      name: 'SEC-05 rejects hardcoded Booking/AppliedCoupon fixtures in production adapters',
      verifier: 'verifications/tier1/security/verify_production_stub_scan.dart',
      files: {
        'lib/adapters/gateway/booking_bff_adapter.dart':
            "final m = {'BK-1': const Booking(bookingCode: 'BK-1')};",
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-05 allows simulated/sandbox adapters and non-hardcoded production adapters',
      verifier: 'verifications/tier1/security/verify_production_stub_scan.dart',
      files: {
        'lib/adapters/gateway/booking_bff_adapter.dart': 'final b = Booking.fromJson(data);',
        'lib/adapters/gateway/sandbox_booking_adapter.dart':
            "final m = {'BK-1': const Booking(bookingCode: 'BK-1')};",
      },
      expectPass: true,
    );

    // UI-15: No hardcoded dynamic data in presentation layer
    await runCase(
      name:
          'UI-15 rejects hardcoded IDR prices, CatalogCategory UI maps, entity constructors, and mock fixtures in presentation widgets',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final price = Text("Rp 28.000");\n'
            'final cats = CatalogCategory.values;\n'
            'final item = CatalogItem(name: "Test");\n'
            'final dummyItems = [];',
        'lib/features/pos_register/presentation/widgets/b.dart':
            'IconData _iconForCategory(CatalogCategory c) => switch (c) { CatalogCategory.bev => LucideIcons.coffee };',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-15 allows dynamic state rendering and CurrencyText in presentation widgets',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'Widget build(context) => CurrencyText(amountMinor: item.unitPriceMinor);',
      },
      expectPass: true,
    );

    // UI-16: Screenshot coverage & manifest drift gate
    await runCase(
      name: 'UI-16 rejects uncaptured modal, manifest drift, and missing elevation title',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tool/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'echo "missing check"\n',
        'tool/screenshot_manifest.txt': 'screenshots/boot/a.png\nscreenshots/boot/stale.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final p = 'screenshots/boot/a.png';\n"
            "final q = 'screenshots/boot/unlisted.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/features/boot/presentation/widgets/b_modal.dart': 'class BModal {}',
        'lib/core/routing/app_route_hosts.dart':
            "final m = SupervisorElevationModal(title: 'Missing Elevation Title');",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-16 passes when script, manifest, test, surfaces, and titles align',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tool/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'TEST_FILE="test/qa_screenshot_capture_test.dart"\n'
            'MANIFEST_FILE="tool/screenshot_manifest.txt"\n'
            'if [[ ! -s "\$rel_path" ]]; then exit 1; fi\n',
        'tool/screenshot_manifest.txt': 'screenshots/boot/a.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final title = 'Unlock Staff Controls';\n"
            "final p = 'screenshots/boot/a.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/core/routing/app_route_hosts.dart':
            "final m = SupervisorElevationModal(title: 'Unlock Staff Controls');",
      },
      expectPass: true,
    );

    // UI-17: Explicit-only & entrance-guarded overlay dismissal (no raw barrierDismissible: true anywhere)
    await runCase(
      name:
          'UI-17 rejects barrierDismissible: true (including anchored_popover.dart), !isBlocking, and nullable ModalSheet default',
      verifier: 'verifications/tier1/ui/verify_modal_barrier_dismissible.dart',
      files: {
        'lib/core/ui/overlays/modal_sheet.dart':
            'Future<void> show({bool? barrierDismissible,}) => '
            'showDialog(barrierDismissible: !isBlocking);',
        'lib/core/ui/overlays/anchored_popover.dart':
            'Future<void> show() => showGeneralDialog(barrierDismissible: true);',
        'lib/features/pos_register/presentation/widgets/held_orders_drawer.dart':
            'Future<void> show() => showGeneralDialog(barrierDismissible: true);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-17 allows barrierDismissible: false default and entrance-guarded anchored_popover',
      verifier: 'verifications/tier1/ui/verify_modal_barrier_dismissible.dart',
      files: {
        'lib/core/ui/overlays/modal_sheet.dart':
            'Future<void> show({bool barrierDismissible = false}) => '
            'showDialog(barrierDismissible: false);',
        'lib/core/ui/overlays/anchored_popover.dart':
            'Future<void> show() => showGeneralDialog(barrierLabel: "Close");',
      },
      expectPass: true,
    );

    // UI-18: Keyboard-inset surface integrity and focus scoping
    await runCase(
      name: 'UI-18 rejects raw viewInsets in features and surface wrapped in keyboard padding',
      verifier: 'verifications/tier1/ui/verify_keyboard_inset_surface_integrity.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/bad_panel.dart':
            'Widget build(BuildContext c) { final keyboardInset = MediaQuery.viewInsetsOf(c).bottom; '
            'return Padding(padding: EdgeInsets.only(bottom: keyboardInset), child: DecoratedBox(decoration: BoxDecoration())); }',
        'lib/features/pos_register/presentation/widgets/bad_surface_wrap.dart':
            'Widget build(BuildContext c) => FocusScopedKeyboardPadding(child: DecoratedBox(decoration: BoxDecoration()));',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-18 allows DecoratedBox outside FocusScopedKeyboardPadding',
      verifier: 'verifications/tier1/ui/verify_keyboard_inset_surface_integrity.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/good_panel.dart':
            'Widget build(BuildContext c) => DecoratedBox(decoration: BoxDecoration(), '
            'child: FocusScopedKeyboardPadding(child: Column()));',
      },
      expectPass: true,
    );

    // TOK-09: Standardized icon size tokens enforcement
    await runCase(
      name: 'TOK-09 rejects raw numeric Icon(size:) and iconSize:',
      verifier: 'verifications/tier1/tokens/verify_icon_size_tokens.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final i = Icon(LucideIcons.x, size: 19);',
        'lib/features/pos_register/presentation/widgets/b.dart':
            'final b = IconButton(iconSize: 22, onPressed: null, icon: Icon(LucideIcons.x));',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-09 allows PosIconSize.* tokens',
      verifier: 'verifications/tier1/tokens/verify_icon_size_tokens.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final i = Icon(LucideIcons.x, size: PosIconSize.lg);',
      },
      expectPass: true,
    );

    // TOK-10: Typography hierarchy & container pairing rules
    await runCase(
      name:
          'TOK-10 rejects displayLg in row widget, overline outside SettingsGroup, and displayLg+headlineLg pairing',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/cart_line_row.dart':
            'final s = PosTypography.displayLg;',
        'lib/features/pos_register/presentation/widgets/bad_hero.dart':
            'final a = PosTypography.displayLg; final b = PosTypography.headlineLg;',
        'lib/features/pos_register/presentation/widgets/bad_overline.dart':
            'final s = PosTypography.overline;',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-10 allows valid typography pairings and overline in SettingsGroup',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/core/ui/primitives/settings_group.dart': 'final s = PosTypography.overline;',
        'lib/features/pos_register/presentation/widgets/cart_line_row.dart':
            'final s = PosTypography.titleMd;',
        'lib/features/payment_execution/presentation/widgets/total_card.dart':
            'final a = PosTypography.displayLg; final b = PosTypography.labelMd;',
      },
      expectPass: true,
    );

    // TOK-11: Spacing & gap token enforcement
    await runCase(
      name: 'TOK-11 rejects raw EdgeInsets, SizedBox gap, and Wrap spacing literals',
      verifier: 'verifications/tier1/tokens/verify_spacing_tokens.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final p = EdgeInsets.all(12); final g = SizedBox(height: 8); final w = Wrap(spacing: 6);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-11 allows Spacing.* tokens, zero literals, and scrollPadding clearance',
      verifier: 'verifications/tier1/tokens/verify_spacing_tokens.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final p = EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: 0); '
            'final g = SizedBox(height: Spacing.sm); '
            'final t = PosTextField(scrollPadding: const EdgeInsets.only(bottom: 96));',
      },
      expectPass: true,
    );

    // TOK-12: Semantic container-to-foreground color pairing
    await runCase(
      name: 'TOK-12 rejects cross-tone colors inside tonal container and palette',
      verifier: 'verifications/tier1/tokens/verify_semantic_container_pairs.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final w = DecoratedBox('
            'decoration: BoxDecoration(color: PosColors.warningContainer), '
            'child: Icon(LucideIcons.info, color: PosColors.onErrorContainer),);',
        'lib/core/ui/primitives/b.dart':
            'const p = _TonePalette('
            'background: PosColors.successContainer, '
            'foreground: PosColors.success,);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-12 allows matching semantic container and foreground pairs',
      verifier: 'verifications/tier1/tokens/verify_semantic_container_pairs.dart',
      files: {
        'lib/features/pos_register/presentation/widgets/a.dart':
            'final w = DecoratedBox('
            'decoration: BoxDecoration(color: PosColors.warningContainer, '
            'border: Border.all(color: PosColors.warning)), '
            'child: Icon(LucideIcons.triangleAlert, color: PosColors.onWarningContainer),);',
        'lib/core/ui/primitives/b.dart':
            'const p = _TonePalette('
            'background: PosColors.successContainer, '
            'foreground: PosColors.onSuccessContainer,);',
      },
      expectPass: true,
    );
  } finally {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  }

  stdout.writeln('\nSelf-test complete: $passed passed, $failed failed.');
  exit(failed == 0 ? 0 : 1);
}
