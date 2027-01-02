import 'dart:convert';
import 'dart:io';

import 'lib/gate_utils.dart';

const String _runnerChecklist = '''
aspect: demo
path_triggers:
  - "lib/**"
criteria:
  - id: DEMO-01
    tier: 1
    verifier: verifications/scan.dart
  - id: DEMO-02
    tier: 1
    verifier: "cmd:git --version"
''';

const String _runnerScan = '''
import 'dart:io';

void main(List<String> args) {
  final root = args.single.substring('--root='.length);
  stdout.writeln('scan stdout detail');
  stderr.writeln('scan stderr noise');
  exit(File('\$root/lib/a.dart').readAsStringSync().contains('BAD') ? 1 : 0);
}
''';

List<int> _zipWithOneFile(String path, String content, {required bool isCompressed}) {
  final raw = utf8.encode(content);
  final stored = isCompressed ? ZLibEncoder(raw: true).convert(raw) : raw;
  final name = utf8.encode(path);
  List<int> u16(int value) => [value & 0xff, value >> 8 & 0xff];
  List<int> u32(int value) => [...u16(value & 0xffff), ...u16(value >> 16)];
  final sharedFields = [
    ...u16(20),
    ...u16(0),
    ...u16(isCompressed ? 8 : 0),
    ...u32(0),
    ...u32(0),
    ...u32(stored.length),
    ...u32(raw.length),
    ...u16(name.length),
    ...u16(0),
  ];
  final file = [...u32(0x04034b50), ...sharedFields, ...name, ...stored];
  final entry = [...u32(0x02014b50), ...u16(20), ...sharedFields, ...List.filled(14, 0), ...name];
  return [
    ...file,
    ...entry,
    ...u32(0x06054b50),
    ...u32(0),
    ...u16(1),
    ...u16(1),
    ...u32(entry.length),
    ...u32(file.length),
    ...u16(0),
  ];
}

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

  Future<void> runGateCase({
    required String name,
    required List<String> args,
    required int expectedExitCode,
    String checklist = _runnerChecklist,
    Map<String, String> committed = const <String, String>{},
    Map<String, String> uncommitted = const <String, String>{},
    String expectedOutput = '',
  }) async {
    final caseDir = Directory('${tmp.path}/case_${passed + failed}')..createSync(recursive: true);
    void write(Map<String, String> files) {
      for (final entry in files.entries) {
        final file = File('${caseDir.path}/${entry.key}');
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(entry.value);
      }
    }

    void git(List<String> gitArgs) {
      final res = Process.runSync('git', [
        '-c',
        'user.name=self-test',
        '-c',
        'user.email=self-test@localhost',
        '-c',
        'commit.gpgsign=false',
        '-c',
        'core.hooksPath=/dev/null',
        ...gitArgs,
      ], workingDirectory: caseDir.path);
      if (res.exitCode != 0) throw StateError('git ${gitArgs.join(' ')}: ${res.stderr}');
    }

    write({
      '.gitignore': 'build/\n',
      'README.md': 'demo\n',
      'lib/a.dart': 'final a = 1;\n',
      'verifications/checklists/demo.yaml': checklist,
      'verifications/scan.dart': _runnerScan,
    });
    git(['init', '-q', '-b', 'main']);
    git(['add', '-A']);
    git(['commit', '-q', '-m', 'base']);
    git(['checkout', '-q', '-b', 'work']);
    if (committed.isNotEmpty) {
      write(committed);
      git(['add', '-A']);
      git(['commit', '-q', '-m', 'work']);
    }
    write(uncommitted);

    final res = await Process.run(Platform.resolvedExecutable, [
      'run',
      '$repoRoot/verifications/tier1/run_tier1_local.dart',
      '--root=${caseDir.path}',
      ...args,
    ], workingDirectory: repoRoot);
    final output = '${res.stdout}${res.stderr}';
    if (res.exitCode == expectedExitCode && output.contains(expectedOutput)) {
      passed++;
      stdout.writeln('  [OK] $name');
    } else {
      failed++;
      stderr.writeln('  [MISMATCH] $name (expected $expectedExitCode, got exit=${res.exitCode})');
      stderr.writeln(output);
    }
  }

  try {
    await runGateCase(
      name: 'RUNNER passes clean code',
      args: ['--strict'],
      expectedExitCode: 0,
      expectedOutput: 'GATE PASSED: all 2 checks',
    );
    await runGateCase(
      name: 'RUNNER catches a committed fault when only README is dirty',
      args: ['--aspect=changed'],
      committed: {'lib/a.dart': "final a = 'BAD';\n"},
      uncommitted: {'README.md': 'edited\n'},
      expectedExitCode: 1,
    );
    await runGateCase(
      name: 'RUNNER runs every check when no checklist covers the change',
      args: ['--aspect=changed'],
      uncommitted: {'README.md': 'edited\n'},
      expectedExitCode: 0,
      expectedOutput: 'GATE PASSED: all 2 checks',
    );
    await runGateCase(
      name: 'RUNNER rejects a rule demoted out of tier 1',
      args: ['--strict'],
      checklist: _runnerChecklist.replaceFirst('tier: 1', 'tier: 2'),
      expectedExitCode: 2,
      expectedOutput: 'must stay at tier 1',
    );
    await runGateCase(
      name: 'RUNNER rejects a rule without a verifier',
      args: ['--strict'],
      checklist: _runnerChecklist.replaceFirst('verifier:', 'verifer:'),
      expectedExitCode: 2,
    );
    await runGateCase(
      name: 'RUNNER rejects an unknown argument',
      args: ['--strcit'],
      expectedExitCode: 2,
    );
    await runGateCase(
      name: 'RUNNER rejects a missing base branch',
      args: ['--aspect=changed', '--base=no-such-branch'],
      expectedExitCode: 2,
    );
    await runGateCase(
      name: 'RUNNER reports --static-only as partial',
      args: ['--static-only'],
      expectedExitCode: 3,
      expectedOutput: 'NOT RUN: DEMO-02',
    );
    await runGateCase(
      name: 'RUNNER prints stdout and stderr of a failed check',
      args: ['--strict'],
      uncommitted: {'lib/a.dart': "final a = 'BAD';\n"},
      expectedExitCode: 1,
      expectedOutput: 'scan stdout detail',
    );

    await runCase(
      name: 'TOK-01 rejects hardcoded Color(0xFF0071E3) in feature screen',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_colors.dart',
      files: {
        'lib/features/register/presentation/screens/'
                'register_screen.dart':
            'final c = Color(0xFF0071E3);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-01 allows Colors.transparent and commented hex',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_colors.dart',
      files: {
        'lib/features/register/presentation/screens/'
                'register_screen.dart':
            '// Color(0xFF0071E3)\nfinal c = Colors.transparent;',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-03 rejects raw fontSize: in TextStyle and copyWith outside tokens.dart',
      verifier: 'verifications/tier1/tokens/verify_typography_tokens.dart',
      files: {
        'lib/core/ui/primitives/a.dart': 'final s = PosTypography.labelSm.copyWith(fontSize: 11);',
        'lib/features/register/presentation/widgets/b.dart':
            'final s = const TextStyle(fontSize: 18);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-03 allows PosTypography tokens and fontSize inside tokens.dart',
      verifier: 'verifications/tier1/tokens/verify_typography_tokens.dart',
      files: {
        'lib/core/theme/tokens.dart': 'final s = const TextStyle(fontSize: 11);',
        'lib/tenants/lumina/lumina_profile.dart': 'const s = PosTypeStyle(fontSize: 18);',
        'lib/core/ui/primitives/a.dart': 'final s = PosTypography.overline;',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-07 rejects em-dash and literal USD',
      verifier: 'verifications/tier1/tokens/verify_copy_hygiene.dart',
      files: {
        'lib/features/register/presentation/screens/'
                'register_screen.dart':
            r"final s = 'Total — \$12.50';",
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-07 allows Dart string interpolation \$orderId',
      verifier: 'verifications/tier1/tokens/verify_copy_hygiene.dart',
      files: {
        'lib/features/register/presentation/screens/'
                'register_screen.dart':
            r"final s = 'Order #$orderId · Ready';",
      },
      expectPass: true,
    );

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

    await runCase(
      name: 'FIN-06 rejects DateTime.now() in lib/domain/fsm/',
      verifier: 'verifications/tier1/financial/verify_dual_clock_usage.dart',
      files: {'lib/domain/fsm/payment_leg_fsm.dart': 'final t = DateTime.now();'},
      expectPass: false,
    );
    await runCase(
      name: 'FIN-06 rejects DateTime.now() in lib/domain/entities/',
      verifier: 'verifications/tier1/financial/verify_dual_clock_usage.dart',
      files: {'lib/domain/entities/session.dart': 'final t = DateTime.now();'},
      expectPass: false,
    );
    await runCase(
      name: 'FIN-06 rejects DateTime.now() in lib/adapters/',
      verifier: 'verifications/tier1/financial/verify_dual_clock_usage.dart',
      files: {'lib/adapters/gateway/foo_adapter.dart': 'final t = DateTime.now();'},
      expectPass: false,
    );
    await runCase(
      name: 'FIN-06 allows DateTime.now() in SystemDualClock adapter',
      verifier: 'verifications/tier1/financial/verify_dual_clock_usage.dart',
      files: {'lib/adapters/gateway/system_dual_clock_adapter.dart': 'final t = DateTime.now();'},
      expectPass: true,
    );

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

    await runCase(
      name: 'SEC-06 rejects empty onPressed: () {}',
      verifier: 'verifications/tier1/security/verify_control_route_coverage.dart',
      files: {
        'lib/features/register/presentation/screens/'
                'register_screen.dart':
            'final b = Button(onPressed: () {});',
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-01 catches circular import cycle',
      verifier: 'verifications/tier1/arch/verify_layer_boundaries.dart',
      files: {'lib/domain/a.dart': "import 'b.dart';", 'lib/domain/b.dart': "import 'a.dart';"},
      expectPass: false,
    );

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
        'lib/domain/financial/money_rounding.dart': 'class MoneyRounding {}',
      },
      expectPass: true,
    );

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
        'lib/features/register/bloc/pos_bloc.dart': 'class PosBloc {}',
        'lib/features/register/presentation/modals/pay_modal.dart': 'class PayModal {}',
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
        'lib/features/register/presentation/screens/'
                'register_screen.dart':
            'class RegisterScreen {}',
      },
      expectPass: true,
    );

    await runCase(
      name: 'DB-02 catches EDC I/O before WAL persistence',
      verifier: 'verifications/tier1/db/verify_wal_before_io.dart',
      files: {
        'lib/features/payment_execution/application/checkout_saga_leg_executor.dart': '''
Future<void> run() async {
  await edcDriver.requestPayment();
  await walRepository.insertLeg();
}
''',
      },
      expectPass: false,
    );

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

    await runCase(
      name: 'STY-02 rejects any double in lib/domain/ even with generic name x',
      verifier: 'verifications/tier1/style/verify_zero_double_domain.dart',
      files: {'lib/domain/financial/calc.dart': 'double x = 100.0;'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-02 allows int basis points in lib/domain/',
      verifier: 'verifications/tier1/style/verify_zero_double_domain.dart',
      files: {'lib/domain/financial/calc.dart': 'const int vatBps = 1100;'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-03 rejects mutable non-final fields in *_state.dart',
      verifier: 'verifications/tier1/style/verify_strict_immutability.dart',
      files: {
        'lib/features/register/presentation/bloc/cart_state.dart': '''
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
        'lib/features/register/presentation/bloc/cart_state.dart': '''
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

    await runCase(
      name: 'STY-06 rejects switch default: branch',
      verifier: 'verifications/tier1/style/verify_exhaustive_switch.dart',
      files: {'lib/domain/fsm/state.dart': 'void f(int x) { switch (x) { default: break; } }'},
      expectPass: false,
    );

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
        'lib/features/register/presentation/screens/a_screen.dart':
            "final ok = a != b; final msg = 'Paid!';",
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-09 rejects raw TextField and TextFormField outside primitives',
      verifier: 'verifications/tier1/ui/verify_input_field_primitives.dart',
      files: {'lib/features/register/presentation/widgets/a.dart': 'final w = TextField();'},
      expectPass: false,
    );
    await runCase(
      name: 'UI-09 allows PosTextField in features and TextField inside primitives',
      verifier: 'verifications/tier1/ui/verify_input_field_primitives.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': 'final w = PosTextField();',
        'lib/core/ui/primitives/pos_text_field.dart': 'final w = TextField();',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-10 rejects Material Icons.* and CupertinoIcons.* in lib/',
      verifier: 'verifications/tier1/ui/verify_rounded_outline_icons.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': 'final i = Icon(Icons.close);',
        'lib/features/register/presentation/widgets/b.dart': 'final i = Icon(CupertinoIcons.add);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-10 allows LucideIcons.* in lib/',
      verifier: 'verifications/tier1/ui/verify_rounded_outline_icons.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': 'final i = Icon(LucideIcons.x);',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-12 rejects raw showDialog/AlertDialog in lib/core/routing/',
      verifier: 'verifications/tier1/ui/verify_layout_composition.dart',
      files: {
        'lib/core/routing/hosts/register_route_host.dart':
            'Future<void> open(context) => showDialog(context: context, builder: (_) => AlertDialog());',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'UI-12 rejects raw Dialog/showDialog/showModalBottomSheet, OutlinedButton, ListTile, Scaffold, and hand-rolled pill BoxDecoration',
      verifier: 'verifications/tier1/ui/verify_layout_composition.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final d = Dialog(child: OutlinedButton(onPressed: null, child: ListTile()));',
        'lib/features/register/presentation/screens/b.dart':
            'Widget build(context) { showDialog(context: context, builder: (_) => Scaffold()); '
            'return DecoratedBox(decoration: BoxDecoration(borderRadius: Radii.pillRadius)); }',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'UI-12 allows PosResponsiveScaffold, PosModalSheet.show, PosSecondaryButton, KeyValueRow, PosStatusPill, and InkWell pillRadius',
      verifier: 'verifications/tier1/ui/verify_layout_composition.dart',
      files: {
        'lib/features/register/presentation/screens/a.dart':
            'Widget build(context) => PosResponsiveScaffold(body: Column(children: ['
            'PosSecondaryButton(label: "Back", onPressed: null),'
            'KeyValueRow(label: "Total", trailing: PosStatusPill(label: "Ready")),'
            'InkWell(borderRadius: Radii.pillRadius, child: PosCountBadge(label: "1")),'
            ']));',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'UI-13 rejects breakpoint offsets, double-nested PosModalSheet, and redundant SingleChildScrollView inside PosModalSheet',
      verifier: 'verifications/tier1/ui/verify_screen_composition_rules.dart',
      files: {
        'lib/features/supervisor_console/presentation/widgets/a.dart':
            'final isTablet = constraints.maxWidth >= Spacing.tabletBreakpoint - 64;',
        'lib/features/boot_shift/presentation/widgets/b.dart':
            'Future<void> show(context) => PosModalSheet.show(context: context, child: B());\n'
            'Widget build(context) => PosModalSheet(child: SingleChildScrollView(child: Column()));',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-13 allows standard breakpoint checks and clean single-shell PosModalSheet',
      verifier: 'verifications/tier1/ui/verify_screen_composition_rules.dart',
      files: {
        'lib/features/supervisor_console/presentation/widgets/a.dart':
            'final isTablet = PosResponsiveScaffold.isTabletWidth(constraints.maxWidth);',
        'lib/features/boot_shift/presentation/widgets/b.dart':
            'Widget build(context) => PosModalSheet(title: "Health", child: Column());',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'UI-14 rejects PosEmptyState in PosSlideOverDrawer without fillViewport, min-height Column wrapper, or SingleChildScrollView',
      verifier: 'verifications/tier1/ui/verify_empty_state_consistency.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget build(context) => PosSlideOverDrawer(child: Column(mainAxisSize: MainAxisSize.min, children: [PosEmptyState()]));',
        'lib/features/register/presentation/widgets/b.dart':
            'Widget build(context) => SingleChildScrollView(child: PosEmptyState());',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-14 allows PosEmptyState directly inside PosSlideOverDrawer with fillViewport',
      verifier: 'verifications/tier1/ui/verify_empty_state_consistency.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget build(context) => PosSlideOverDrawer(fillViewport: isEmpty, child: isEmpty ? PosEmptyState() : ListView());',
        'lib/features/register/presentation/widgets/b.dart':
            'Widget build(context) => Expanded(child: PosEmptyState());',
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-09 rejects disallowed top-level repository directory',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/main.dart': 'void main() {}',
        'packages/pos_lints/lib/pos_lints.dart': 'void main() {}',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 rejects non-canonical top-level directories and loose Dart files in test/',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/main.dart': 'void main() {}',
        'test/fakes/fake_booking_port.dart': 'class FakeBookingPort {}',
        'test/features/boot_shift/open_shift_test.dart': 'void main() {}',
        'test/goldens/sample_golden_test.dart': 'void main() {}',
        'test/widget_test.dart': 'void main() {}',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-09 allows canonical test/ directories and root harness allowlist',
      verifier: 'verifications/tier1/arch/verify_repo_taxonomy.dart',
      files: {
        'lib/main.dart': 'void main() {}',
        'test/unit/sample_test.dart': 'void main() {}',
        'test/widget/sample_test.dart': 'void main() {}',
        'test/golden/sample_golden_test.dart': 'void main() {}',
        'test/integration/sample_test.dart': 'void main() {}',
        'test/flutter_test_config.dart': 'Future<void> testExecutable(f) async {}',
        'test/qa_screenshot_capture_test.dart': 'void main() {}',
      },
      expectPass: true,
    );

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

    await runCase(
      name:
          'UI-15 rejects hardcoded prices, CatalogCategory UI maps, entity constructors, and mock fixtures in presentation widgets',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final price = Text("Rp 28.000");\n'
            'final cats = CatalogCategory.values;\n'
            'final item = CatalogItem(name: "Test");\n'
            'final dummyItems = [];',
        'lib/features/register/presentation/widgets/b.dart':
            'IconData _iconForCategory(CatalogCategory c) => switch (c) { CatalogCategory.bev => LucideIcons.coffee };',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-15 rejects hardcoded dynamic const list with priceMinor in tenant custom plugins',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/tenants/demo/custom/demo_modal.dart':
            'const List<dynamic> items = <dynamic>[Item(priceMinor: 1000)];\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-15 rejects hardcoded default runtime IDs in BLoCs and capabilities',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/features/register/presentation/bloc/booking_bloc.dart':
            "class BookingBloc { BookingBloc({this.terminalId = 'POS-TERM-01'}); final String terminalId; }\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-15 allows dynamic state rendering and PosCurrencyText in presentation widgets',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget build(context) => PosCurrencyText(amountMinor: item.unitPriceMinor);',
        'lib/features/register/presentation/bloc/booking_bloc.dart':
            'class BookingBloc { BookingBloc({required this.terminalId}); final String terminalId; }\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-16 rejects uncaptured modal, manifest drift, and missing elevation title',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tools/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'echo "missing check"\n',
        'tools/screenshot_manifest.txt':
            'screenshots/default/boot/main/a.png\nscreenshots/default/boot/main/stale.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final p = 'screenshots/default/boot/main/a.png';\n"
            "final q = 'screenshots/default/boot/main/unlisted.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/features/boot/presentation/widgets/b_modal.dart': 'class BModal {}',
        'lib/core/routing/hosts/register_route_host.dart':
            "final m = SupervisorElevationModal(title: 'Missing Elevation Title');",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-16 passes when script, manifest, test, surfaces, and titles align',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tools/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'TEST_FILE="test/qa_screenshot_capture_test.dart"\n'
            'MANIFEST_FILE="tools/screenshot_manifest.txt"\n'
            'if [[ ! -s "\$rel_path" ]]; then exit 1; fi\n',
        'tools/screenshot_manifest.txt': 'screenshots/default/boot/main/a.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final title = 'Unlock Staff Controls';\n"
            "final p = 'screenshots/default/boot/main/a.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/core/routing/hosts/register_route_host.dart':
            "final m = SupervisorElevationModal(title: 'Unlock Staff Controls');",
      },
      expectPass: true,
    );
    await runCase(
      name: 'UI-16 rejects an uncaptured elevation title read from strings',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tools/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'TEST_FILE="test/qa_screenshot_capture_test.dart"\n'
            'MANIFEST_FILE="tools/screenshot_manifest.txt"\n'
            'if [[ ! -s "\$rel_path" ]]; then exit 1; fi\n',
        'tools/screenshot_manifest.txt': 'screenshots/default/boot/main/a.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final title = 'Unlock Staff Controls';\n"
            "final p = 'screenshots/default/boot/main/a.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/core/routing/hosts/register_route_host.dart':
            'final m = SupervisorElevationModal(title: context.strings.bootShift.unlockTitle);',
        'lib/core/copy/strings/boot_shift_strings_en.dart':
            "String get unlockTitle => 'Never Captured';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-16 allows a captured elevation title read from strings',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tools/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'TEST_FILE="test/qa_screenshot_capture_test.dart"\n'
            'MANIFEST_FILE="tools/screenshot_manifest.txt"\n'
            'if [[ ! -s "\$rel_path" ]]; then exit 1; fi\n',
        'tools/screenshot_manifest.txt': 'screenshots/default/boot/main/a.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final title = 'Unlock Staff Controls';\n"
            "final p = 'screenshots/default/boot/main/a.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/core/routing/hosts/register_route_host.dart':
            'final m = SupervisorElevationModal(title: context.strings.bootShift.unlockTitle);',
        'lib/core/copy/strings/boot_shift_strings_en.dart':
            "String get unlockTitle => 'Unlock Staff Controls';\n",
      },
      expectPass: true,
    );
    await runCase(
      name: 'UI-16 rejects a screenshot outside tenant/area/screen folders',
      verifier: 'verifications/tier1/ui/verify_screenshot_coverage.dart',
      files: {
        'tools/screenshots.sh':
            '#!/usr/bin/env bash\n'
            'TEST_FILE="test/qa_screenshot_capture_test.dart"\n'
            'MANIFEST_FILE="tools/screenshot_manifest.txt"\n'
            'if [[ ! -s "\$rel_path" ]]; then exit 1; fi\n',
        'tools/screenshot_manifest.txt': 'screenshots/boot/a.png\n',
        'test/qa_screenshot_capture_test.dart':
            "import 'package:pos/features/boot/presentation/screens/a_screen.dart';\n"
            "final title = 'Unlock Staff Controls';\n"
            "final p = 'screenshots/boot/a.png';\n",
        'lib/features/boot/presentation/screens/a_screen.dart': 'class AScreen {}',
        'lib/core/routing/hosts/register_route_host.dart':
            "final m = SupervisorElevationModal(title: 'Unlock Staff Controls');",
      },
      expectPass: false,
    );

    await runCase(
      name:
          'UI-17 rejects barrierDismissible: true (including anchored_popover.dart), !isBlocking, and nullable PosModalSheet default',
      verifier: 'verifications/tier1/ui/verify_modal_barrier_dismissible.dart',
      files: {
        'lib/core/ui/overlays/pos_modal_sheet.dart':
            'Future<void> show({bool? barrierDismissible,}) => '
            'showDialog(barrierDismissible: !isBlocking);',
        'lib/core/ui/overlays/pos_anchored_popover.dart':
            'Future<void> show() => showGeneralDialog(barrierDismissible: true);',
        'lib/features/register/presentation/widgets/held_orders_drawer.dart':
            'Future<void> show() => showGeneralDialog(barrierDismissible: true);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-17 allows barrierDismissible: false default and entrance-guarded anchored_popover',
      verifier: 'verifications/tier1/ui/verify_modal_barrier_dismissible.dart',
      files: {
        'lib/core/ui/overlays/pos_modal_sheet.dart':
            'Future<void> show({bool barrierDismissible = false}) => '
            'showDialog(barrierDismissible: false);',
        'lib/core/ui/overlays/pos_anchored_popover.dart':
            'Future<void> show() => showGeneralDialog(barrierLabel: "Close");',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-18 rejects raw viewInsets in features and surface wrapped in keyboard padding',
      verifier: 'verifications/tier1/ui/verify_keyboard_inset_surface_integrity.dart',
      files: {
        'lib/features/register/presentation/widgets/bad_panel.dart':
            'Widget build(BuildContext c) { final keyboardInset = MediaQuery.viewInsetsOf(c).bottom; '
            'return Padding(padding: EdgeInsets.only(bottom: keyboardInset), child: DecoratedBox(decoration: BoxDecoration())); }',
        'lib/features/register/presentation/widgets/bad_surface_wrap.dart':
            'Widget build(BuildContext c) => PosFocusScopedKeyboardPadding(child: DecoratedBox(decoration: BoxDecoration()));',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-18 allows DecoratedBox outside PosFocusScopedKeyboardPadding',
      verifier: 'verifications/tier1/ui/verify_keyboard_inset_surface_integrity.dart',
      files: {
        'lib/features/register/presentation/widgets/good_panel.dart':
            'Widget build(BuildContext c) => DecoratedBox(decoration: BoxDecoration(), '
            'child: PosFocusScopedKeyboardPadding(child: Column()));',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'UI-19 rejects raw showDialog, unstyled showModalBottomSheet, linear showGeneralDialog, '
          'missing curve, hardcoded Duration.zero, abrupt viewInsets Padding, and raw PosModalSheet step swap',
      verifier: 'verifications/tier1/ui/verify_smooth_motion_transitions.dart',
      files: {
        'lib/core/ui/overlays/bad_modal.dart':
            'Future<void> open(c) => showDialog(context: c, builder: (_) => SizedBox());\n'
            'Future<void> sheet(c) => showModalBottomSheet(context: c, builder: (_) => SizedBox());',
        'lib/core/ui/overlays/linear_popover.dart':
            'Future<void> open(c) => showGeneralDialog(context: c, transitionDuration: Motion.surfaceEnter, '
            'pageBuilder: (_, _, _) => SizedBox(), transitionBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child));',
        'lib/core/ui/overlays/bad_inset.dart':
            'Widget build(c) { final k = MediaQuery.viewInsetsOf(c).bottom; '
            'return Padding(padding: EdgeInsets.only(bottom: k), child: SizedBox()); }',
        'lib/core/ui/primitives/bad_anim.dart':
            'Widget build(c) => AnimatedContainer(duration: Duration.zero, child: SizedBox());',
        'lib/features/boot_shift/presentation/widgets/bad_steps.dart':
            'Widget build(c) => PosModalSheet(title: "Steps", child: isFirst ? FirstStep() : SecondStep());',
        'lib/features/boot_shift/presentation/widgets/bad_inline_modal.dart':
            'Widget build(c) => Column(children: [\n'
            '  if (confirming)\n'
            '    Row()\n'
            '  else\n'
            '    Row()\n'
            ']);',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'UI-19 allows curved showGeneralDialog, styled showModalBottomSheet, '
          'ternary reduced-motion duration, AnimatedPadding viewInsets, and AnimatedSwitcher PosModalSheet steps',
      verifier: 'verifications/tier1/ui/verify_smooth_motion_transitions.dart',
      files: {
        'lib/core/ui/overlays/good_modal.dart':
            'Future<void> open(c) => showGeneralDialog(context: c, transitionDuration: Motion.surfaceEnter, '
            'pageBuilder: (_, _, _) => SizedBox(), transitionBuilder: (_, a, _, child) => '
            'FadeTransition(opacity: CurvedAnimation(parent: a, curve: Motion.surfaceEnterCurve), child: child));\n'
            'Future<void> sheet(c) => showModalBottomSheet(context: c, '
            'sheetAnimationStyle: AnimationStyle(duration: Motion.surfaceEnter), builder: (_) => SizedBox());\n'
            'Widget build(c) { final k = MediaQuery.viewInsetsOf(c).bottom; '
            'return AnimatedPadding(duration: Motion.stateChange, curve: Motion.stateChangeCurve, '
            'padding: EdgeInsets.only(bottom: k), child: SizedBox()); }',
        'lib/core/ui/primitives/good_anim.dart':
            'Widget build(c) => AnimatedContainer(duration: off ? Duration.zero : Motion.stateChange, '
            'curve: Motion.stateChangeCurve, child: SizedBox());',
        'lib/features/boot_shift/presentation/widgets/good_steps.dart':
            'Widget build(c) => PosModalSheet(title: "Steps", child: AnimatedSize(duration: Motion.surfaceEnter, '
            'curve: Motion.surfaceEnterCurve, child: AnimatedSwitcher(duration: Motion.surfaceEnter, '
            'switchInCurve: Motion.surfaceEnterCurve, switchOutCurve: Motion.surfaceExitCurve, '
            'child: isFirst ? FirstStep() : SecondStep())));',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'UI-20 rejects isSelfCheckout/AccessMode branching in shared widgets and padded IconButton(constraints: BoxConstraints())',
      verifier: 'verifications/tier1/ui/verify_mode_policy_boundary.dart',
      files: {
        'lib/features/register/presentation/widgets/bad_cart.dart':
            'Widget build(c) => isSelfCheckout ? SizedBox() : Row();',
        'lib/features/register/presentation/widgets/bad_branch.dart':
            'Widget build(c) => mode == AccessMode.selfCheckout ? SizedBox() : Row();',
        'lib/features/register/presentation/widgets/bad_icon.dart':
            'Widget build(c) => IconButton(onPressed: () {}, icon: Icon(LucideIcons.info), '
            'padding: EdgeInsets.zero, constraints: const BoxConstraints());',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'UI-20 allows policy-driven widgets, screen-boundary mode mapping, and compact InkWell or shrinkWrap IconButton',
      verifier: 'verifications/tier1/ui/verify_mode_policy_boundary.dart',
      files: {
        'lib/features/register/presentation/screens/good_screen.dart':
            'Widget build(c) => accessMode.isSelfCheckout ? SizedBox() : Row();',
        'lib/features/register/presentation/widgets/good_cart.dart':
            'Widget build(c) => policy.canHoldOrders ? PosSecondaryButton() : SizedBox();',
        'lib/features/register/presentation/widgets/good_icon.dart':
            'Widget build(c) => IconButton(onPressed: () {}, icon: Icon(LucideIcons.info), '
            'style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap), '
            'constraints: const BoxConstraints());',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-09 rejects raw numeric Icon(size:) and iconSize:',
      verifier: 'verifications/tier1/tokens/verify_icon_size_tokens.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final i = Icon(LucideIcons.x, size: 19);',
        'lib/features/register/presentation/widgets/b.dart':
            'final b = IconButton(iconSize: 22, onPressed: null, icon: Icon(LucideIcons.x));',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-09 allows PosIconSize.* tokens',
      verifier: 'verifications/tier1/tokens/verify_icon_size_tokens.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final i = Icon(LucideIcons.x, size: PosIconSize.lg);',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'TOK-10 rejects displayLg in row widget, overline outside PosSettingsGroup, and displayLg+headlineLg pairing',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/features/register/presentation/widgets/cart_line_row.dart':
            'final s = PosTypography.displayLg;',
        'lib/features/register/presentation/widgets/bad_hero.dart':
            'final a = PosTypography.displayLg; final b = PosTypography.headlineLg;',
        'lib/features/register/presentation/widgets/bad_overline.dart':
            'final s = PosTypography.overline;',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-10 allows valid typography pairings and overline in PosSettingsGroup',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/core/ui/primitives/pos_settings_group.dart': 'final s = PosTypography.overline;',
        'lib/features/register/presentation/widgets/cart_line_row.dart':
            'final s = PosTypography.titleMd;',
        'lib/features/payment_execution/presentation/widgets/total_card.dart':
            'final a = PosTypography.displayLg; final b = PosTypography.labelMd;',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-11 rejects raw EdgeInsets, SizedBox gap, and Wrap spacing literals',
      verifier: 'verifications/tier1/tokens/verify_spacing_tokens.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final p = EdgeInsets.all(12); final g = SizedBox(height: 8); final w = Wrap(spacing: 6);',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-11 allows Spacing.* tokens, zero literals, and scrollPadding clearance',
      verifier: 'verifications/tier1/tokens/verify_spacing_tokens.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final p = EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: 0); '
            'final g = SizedBox(height: Spacing.sm); '
            'final t = PosTextField(scrollPadding: const EdgeInsets.only(bottom: 96));',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-12 rejects cross-tone colors inside tonal container and palette',
      verifier: 'verifications/tier1/tokens/verify_semantic_container_pairs.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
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
        'lib/features/register/presentation/widgets/a.dart':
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

    await runCase(
      name:
          'ARCH-10 rejects Cubit, mutable application controller, staging setState, and Bloc-less route host setState',
      verifier: 'verifications/tier1/arch/verify_bloc_only_state_management.dart',
      files: {
        'lib/features/register/presentation/bloc/sample_cubit.dart':
            'class SampleCubit extends Cubit<int> {}',
        'lib/features/chaos_console/application/sample_controller.dart':
            'class SampleController {}',
        'lib/main_staging.dart': 'class _StagingState { void f() { setState(() {}); } }',
        'lib/core/routing/hosts/register_route_host.dart':
            'class _ReceiptRouteHostState { void f() { setState(() {}); } }',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-10 allows Bloc and route hosts backed by a Bloc',
      verifier: 'verifications/tier1/arch/verify_bloc_only_state_management.dart',
      files: {
        'lib/features/register/presentation/bloc/sample_bloc.dart':
            'class SampleBloc extends Bloc<Object, int> {}',
        'lib/core/routing/hosts/register_route_host.dart':
            'class _ReceiptRouteHostState { final b = SampleBloc(); void f() { setState(() {}); } }',
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-08 rejects missing AGENTS.md rule IDs and verifier paths',
      verifier: 'verifications/tier1/arch/verify_agents_md_drift.dart',
      files: {
        'AGENTS.md': 'Rule ARCH-99 at verifications/tier1/arch/missing.dart',
        'verifications/checklists/arch.yaml':
            'aspect: arch\npath_triggers:\n  - "lib/**"\ncriteria:\n'
            '  - id: ARCH-01\n'
            '    tier: 1\n'
            '    verifier: verifications/tier1/arch/missing.dart\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-08 allows matching AGENTS.md and checklist rules',
      verifier: 'verifications/tier1/arch/verify_agents_md_drift.dart',
      files: {
        'lib/a.dart': '',
        'AGENTS.md': 'Rule ARCH-01 at verifications/tier1/arch/gate.dart',
        'verifications/tier1/arch/gate.dart': 'void main() {}',
        'verifications/checklists/arch.yaml':
            'aspect: arch\npath_triggers:\n  - "lib/**"\ncriteria:\n'
            '  - id: ARCH-01\n'
            '    tier: 1\n'
            '    verifier: verifications/tier1/arch/gate.dart\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-04 rejects cross-feature import',
      verifier: 'verifications/tier1/arch/verify_cross_feature_isolation.dart',
      files: {
        'pubspec.yaml': 'name: pos\n',
        'lib/features/auth/presentation/a.dart':
            "import 'package:pos/features/register/presentation/b.dart';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-04 allows same-feature import',
      verifier: 'verifications/tier1/arch/verify_cross_feature_isolation.dart',
      files: {
        'pubspec.yaml': 'name: pos\n',
        'lib/features/auth/presentation/a.dart':
            "import 'package:pos/features/auth/domain/b.dart';\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-02 rejects flutter import in domain',
      verifier: 'verifications/tier1/arch/verify_domain_purity.dart',
      files: {
        'pubspec.yaml': 'name: pos\n',
        'lib/domain/entities/order.dart': "import 'package:flutter/material.dart';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-02 allows pure dart domain import',
      verifier: 'verifications/tier1/arch/verify_domain_purity.dart',
      files: {
        'pubspec.yaml': 'name: pos\n',
        'lib/domain/entities/order.dart': "import 'dart:async';\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-05 rejects Dio instantiation and inline tax math in widget',
      verifier: 'verifications/tier1/arch/verify_no_logic_in_widgets.dart',
      files: {
        'lib/features/register/presentation/widgets/cart.dart':
            'final d = Dio();\nfinal tax = subtotal * 0.11;\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-05 allows pure presentation widget',
      verifier: 'verifications/tier1/arch/verify_no_logic_in_widgets.dart',
      files: {'lib/features/register/presentation/widgets/cart.dart': 'class CartWidget {}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-03 rejects flutter_bloc import in core UI primitive',
      verifier: 'verifications/tier1/arch/verify_primitive_isolation.dart',
      files: {
        'pubspec.yaml': 'name: pos\n',
        'lib/core/ui/primitives/btn.dart': "import 'package:flutter_bloc/flutter_bloc.dart';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-03 allows pure primitive import',
      verifier: 'verifications/tier1/arch/verify_primitive_isolation.dart',
      files: {
        'pubspec.yaml': 'name: pos\n',
        'lib/core/ui/primitives/btn.dart': "import 'package:flutter/material.dart';\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'DB-04 rejects customSelect outside DAOs',
      verifier: 'verifications/tier1/db/verify_no_raw_sql_outside_dao.dart',
      files: {
        'lib/features/register/application/svc.dart':
            "Future<void> f(db) async { await db.customSelect('SELECT 1'); }\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-04 allows customSelect inside DAOs',
      verifier: 'verifications/tier1/db/verify_no_raw_sql_outside_dao.dart',
      files: {
        'lib/adapters/database/daos/order_dao.dart':
            "Future<void> f(db) async { await db.customSelect('SELECT 1'); }\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'DB-07 rejects insert before row null-check in resume transaction',
      verifier: 'verifications/tier1/db/verify_read_before_write_tx.dart',
      files: {
        'lib/adapters/database/daos/held_order_dao.dart':
            'Future<void> resumeHeldOrder() async {\n'
            '  await _insertHeldOrder();\n'
            '  if (row == null) return;\n'
            '}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-07 allows row null-check before insert in resume transaction',
      verifier: 'verifications/tier1/db/verify_read_before_write_tx.dart',
      files: {
        'lib/adapters/database/daos/held_order_dao.dart':
            'Future<void> resumeHeldOrder() async {\n'
            '  final row = await _load();\n'
            '  if (row == null) return;\n'
            '  await _insertHeldOrder();\n'
            '}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'FIN-09 rejects monetary entrypoint without non-positive guard',
      verifier: 'verifications/tier1/financial/verify_positive_monetary_guards.dart',
      files: {
        'lib/features/receipt_offline/application/refund_service.dart':
            'void executeRefund(int amountMinor) {\n  process(amountMinor);\n}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-09 allows monetary entrypoint with <= 0 guard',
      verifier: 'verifications/tier1/financial/verify_positive_monetary_guards.dart',
      files: {
        'lib/features/receipt_offline/application/refund_service.dart':
            'void executeRefund(int amountMinor) {\n'
            '  if (amountMinor <= 0) return;\n'
            '  process(amountMinor);\n'
            '}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'FIN-08 rejects signed varianceMinor fold without abs()',
      verifier: 'verifications/tier1/financial/verify_variance_abs_aggregation.dart',
      files: {
        'lib/domain/financial/eod.dart':
            'final total = rows.fold(0, (s, r) => s + r.varianceMinor);\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-08 allows varianceMinor.abs() fold',
      verifier: 'verifications/tier1/financial/verify_variance_abs_aggregation.dart',
      files: {
        'lib/domain/financial/eod.dart':
            'final total = rows.fold(0, (s, r) => s + r.varianceMinor.abs());\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'FIN-10 rejects raw int *Minor field in lib/domain/',
      verifier: 'verifications/tier1/financial/verify_money_value_object.dart',
      files: {
        'lib/domain/entities/sample.dart':
            'class Sample { const Sample(this.amountMinor); final int amountMinor; }\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-10 rejects legacy MoneyIdr reference in lib/domain/',
      verifier: 'verifications/tier1/financial/verify_money_value_object.dart',
      files: {
        'lib/domain/entities/sample.dart':
            'class Sample { const Sample(this.amountMinor); final MoneyIdr amountMinor; }\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-10 allows Money value object in lib/domain/ and lib/ports/',
      verifier: 'verifications/tier1/financial/verify_money_value_object.dart',
      files: {
        'lib/domain/entities/sample.dart':
            'class Sample { const Sample(this.amountMinor); final Money amountMinor; }\n',
        'lib/ports/sample_port.dart':
            'abstract interface class SamplePort { void charge(Money amountMinor); }\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'SEC-07 rejects ENABLE_CHAOS without !kReleaseMode',
      verifier: 'verifications/tier1/security/verify_chaos_release_lock.dart',
      files: {'lib/main_staging.dart': "const chaos = bool.fromEnvironment('ENABLE_CHAOS');\n"},
      expectPass: false,
    );
    await runCase(
      name: 'SEC-07 allows ENABLE_CHAOS paired with !kReleaseMode',
      verifier: 'verifications/tier1/security/verify_chaos_release_lock.dart',
      files: {
        'lib/main_staging.dart':
            "const chaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'SEC-03 rejects hardcoded secret key',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/adapters/gateway/client.dart': "const key = 'xnd_production_1234567890abcdef';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-03 allows env-loaded key reference',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/adapters/gateway/client.dart': "const key = String.fromEnvironment('GATEWAY_KEY');\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'SEC-02 rejects unmasked pan logging',
      verifier: 'verifications/tier1/security/verify_no_raw_pan_logs.dart',
      files: {
        'lib/adapters/edc/driver.dart':
            r"void f(String pan) { debugPrint('pan=$pan'); }"
            '\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-02 allows PanMasker.sanitize logging',
      verifier: 'verifications/tier1/security/verify_no_raw_pan_logs.dart',
      files: {
        'lib/adapters/edc/driver.dart':
            "void f(String pan) { debugPrint(PanMasker.sanitize(pan)); }\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'SEC-08 rejects case-insensitive UUID dedup without toLowerCase()',
      verifier: 'verifications/tier1/security/verify_uuid_case_normalization.dart',
      files: {
        'lib/adapters/gateway/dedup.dart':
            'final r = RegExp(p, caseSensitive: false);\n'
            'bool seen(String k) => _usedKeys.contains(k);\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-08 allows UUID dedup with toLowerCase()',
      verifier: 'verifications/tier1/security/verify_uuid_case_normalization.dart',
      files: {
        'lib/adapters/gateway/dedup.dart':
            'final r = RegExp(p, caseSensitive: false);\n'
            'bool seen(String k) => _usedKeys.contains(k.toLowerCase());\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-09 rejects emit() after await without isClosed guard',
      verifier: 'verifications/tier1/style/verify_bloc_async_emit_guard.dart',
      files: {
        'lib/features/auth/presentation/bloc/auth_bloc.dart':
            'Future<void> _onTap() async {\n'
            '  await fetch();\n'
            '  emit(1);\n'
            '}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-09 allows emit() after await guarded by isClosed',
      verifier: 'verifications/tier1/style/verify_bloc_async_emit_guard.dart',
      files: {
        'lib/features/auth/presentation/bloc/auth_bloc.dart':
            'Future<void> _onTap() async {\n'
            '  await fetch();\n'
            '  if (isClosed) return;\n'
            '  emit(1);\n'
            '}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-10 rejects empty catch block and sync throw in Stream method',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/adapters/edc/driver.dart':
            'void a() { try { b(); } catch (e) {} }\n'
            'Stream<int> watch() {\n  throw StateError(\'bad\');\n}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-10 allows non-empty catch and async* Stream throw',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/adapters/edc/driver.dart':
            'void a() { try { b(); } catch (e) { report(e); } }\n'
            'Stream<int> watch() async* {\n  throw StateError(\'bad\');\n}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-01 rejects dynamic type in domain',
      verifier: 'verifications/tier1/style/verify_explicit_types.dart',
      files: {'lib/domain/entities/order.dart': 'final dynamic x = 1;\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-01 allows explicit static type in domain',
      verifier: 'verifications/tier1/style/verify_explicit_types.dart',
      files: {'lib/domain/entities/order.dart': 'final int x = 1;\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-04 rejects multiple public types in one file',
      verifier: 'verifications/tier1/style/verify_file_modularity.dart',
      files: {'lib/domain/entities/pair.dart': 'class Alpha {}\nclass Beta {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-04 allows single public type per file',
      verifier: 'verifications/tier1/style/verify_file_modularity.dart',
      files: {'lib/domain/entities/alpha.dart': 'class Alpha {}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-05 rejects positional bool parameter',
      verifier: 'verifications/tier1/style/verify_named_params.dart',
      files: {'lib/domain/entities/order.dart': 'void setFlag(bool enabled) {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-05 allows named bool parameter',
      verifier: 'verifications/tier1/style/verify_named_params.dart',
      files: {'lib/domain/entities/order.dart': 'void setFlag({required bool enabled}) {}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-11 rejects hardcoded const passed: true list in runner',
      verifier: 'verifications/tier1/style/verify_no_hardcoded_runner_pass.dart',
      files: {
        'lib/features/chaos_console/application/demo_runner.dart':
            'List<Object> run() {\n  return const [Result(passed: true)];\n}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-11 allows dynamic runner results',
      verifier: 'verifications/tier1/style/verify_no_hardcoded_runner_pass.dart',
      files: {
        'lib/features/chaos_console/application/demo_runner.dart':
            'List<Object> run(bool ok) {\n  return [Result(passed: ok)];\n}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-14 rejects manual Random() and flutter_test in *_pbt_test.dart',
      verifier: 'verifications/tier1/style/verify_glados_pbt.dart',
      files: {
        'test/unit/bad_pbt_test.dart':
            "import 'dart:math';\n"
            "import 'package:flutter_test/flutter_test.dart';\n"
            'void main() { final r = Random(42); expect(r.nextInt(1), 0); }',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-14 allows glados-based *_pbt_test.dart',
      verifier: 'verifications/tier1/style/verify_glados_pbt.dart',
      files: {
        'test/unit/good_pbt_test.dart':
            "import 'package:glados/glados.dart';\n"
            "void main() { Glados<int>().test('ok', (int x) => expect(x, x)); }",
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-13 rejects inline comments',
      verifier: 'verifications/tier1/style/verify_no_inline_comments.dart',
      files: {'lib/sample.dart': '// forbidden\nfinal int x = 1;\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-13 rejects inline comments in arbitrary new top-level folder',
      verifier: 'verifications/tier1/style/verify_no_inline_comments.dart',
      files: {'scratch_pkg/sample.dart': '// forbidden\nfinal int x = 1;\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-13 ignores excluded build/ and hidden directories',
      verifier: 'verifications/tier1/style/verify_no_inline_comments.dart',
      files: {
        'build/generated.dart': '// generated comment\nfinal int x = 1;\n',
        '.dart_tool/internal.dart': '// tool comment\nfinal int y = 2;\n',
      },
      expectPass: true,
    );
    await runCase(
      name: 'STY-13 allows ignore directives without comments',
      verifier: 'verifications/tier1/style/verify_no_inline_comments.dart',
      files: {'lib/sample.dart': '// ignore: avoid_print\nfinal int x = 1;\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-12 rejects re-resolving idempotencyKey in request body',
      verifier: 'verifications/tier1/style/verify_single_idempotency_resolution.dart',
      files: {
        'lib/adapters/gateway/client.dart':
            "final body = {'idempotencyKey': _resolveIdempotencyKey(a)};\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-12 allows reusing pre-resolved idempotencyKey variable',
      verifier: 'verifications/tier1/style/verify_single_idempotency_resolution.dart',
      files: {
        'lib/adapters/gateway/client.dart':
            "final key = _resolveIdempotencyKey(a);\nfinal body = {'idempotencyKey': key};\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-08 rejects dark background and missing back nav in chaos console',
      verifier: 'verifications/tier1/tokens/verify_light_mode_06.dart',
      files: {
        'lib/features/chaos_console/presentation/screens/chaos.dart':
            'final c = Color(0xFF101010);\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-08 allows light-mode chaos console with back nav and horizontal scroll',
      verifier: 'verifications/tier1/tokens/verify_light_mode_06.dart',
      files: {
        'lib/features/chaos_console/presentation/screens/chaos.dart':
            "const back = '← Register';\nconst dir = Axis.horizontal;\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-05 rejects missing surfaceTintColor and elevation in theme.dart',
      verifier: 'verifications/tier1/tokens/verify_m3_surface_tint.dart',
      files: {'lib/core/theme/theme.dart': 'final theme = ThemeData();\n'},
      expectPass: false,
    );
    await runCase(
      name: 'TOK-05 allows flattened Card, Dialog, and BottomSheet themes',
      verifier: 'verifications/tier1/tokens/verify_m3_surface_tint.dart',
      files: {
        'lib/core/theme/theme.dart':
            'final c = CardThemeData(elevation: 0, surfaceTintColor: Colors.transparent);\n'
            'final d = DialogThemeData(surfaceTintColor: Colors.transparent);\n'
            'final b = BottomSheetThemeData(surfaceTintColor: Colors.transparent);\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-02 rejects raw BorderRadius.circular in feature',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_radii.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final r = BorderRadius.circular(12);\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-02 allows Radii tokens in feature',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_radii.dart',
      files: {'lib/features/register/presentation/widgets/a.dart': 'final r = Radii.cardRadius;\n'},
      expectPass: true,
    );

    await runCase(
      name: 'TOK-04 rejects raw Rp currency string in feature',
      verifier: 'verifications/tier1/tokens/verify_tabular_numerals.dart',
      files: {'lib/features/register/presentation/widgets/a.dart': "const s = 'Rp 15.000';\n"},
      expectPass: false,
    );
    await runCase(
      name: 'TOK-04 allows tabularFigures primitive without raw Rp strings',
      verifier: 'verifications/tier1/tokens/verify_tabular_numerals.dart',
      files: {
        'lib/core/ui/primitives/pos_currency_text.dart':
            'const f = FontFeature.tabularFigures();\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'TOK-06 rejects touch target height below 48dp',
      verifier: 'verifications/tier1/tokens/verify_touch_targets.dart',
      files: {'lib/core/ui/primitives/pos_primary_button.dart': 'const double minHeight = 36;\n'},
      expectPass: false,
    );
    await runCase(
      name: 'TOK-06 allows touch target height >= 48dp',
      verifier: 'verifications/tier1/tokens/verify_touch_targets.dart',
      files: {'lib/core/ui/primitives/pos_primary_button.dart': 'const double minHeight = 48;\n'},
      expectPass: true,
    );

    await runCase(
      name: 'UI-11 rejects overly long text inside narrow SizedBox',
      verifier: 'verifications/tier1/ui/verify_container_text_length.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            "final w = SizedBox(width: 80, child: Text('This label is far too long for width'));\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-11 allows short text inside SizedBox',
      verifier: 'verifications/tier1/ui/verify_container_text_length.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            "final w = SizedBox(width: 160, child: Text('Total'));\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-07 rejects volatile ValueKey paired with initialValue on TextFormField',
      verifier: 'verifications/tier1/ui/verify_form_field_key_stability.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final w = TextFormField(key: ValueKey(amountMinor), initialValue: s);\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-07 allows stable TextFormField without volatile ValueKey',
      verifier: 'verifications/tier1/ui/verify_form_field_key_stability.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'final w = TextFormField(key: ValueKey(id), controller: c);\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-08 rejects WAL jargon in user-facing UI and missing viewInsetsOf in PosModalSheet',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/core/ui/overlays/pos_modal_sheet.dart': 'class PosModalSheet {}\n',
        'lib/features/payment_execution/presentation/widgets/a.dart':
            "const msg = 'Saved to WAL';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-08 allows plain copy and viewInsetsOf in PosModalSheet',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/core/ui/overlays/pos_modal_sheet.dart':
            'class PosModalSheet { double b(c) => MediaQuery.viewInsetsOf(c).bottom; }\n',
        'lib/features/payment_execution/presentation/widgets/a.dart':
            "const msg = 'Saved locally';\n",
      },
      expectPass: true,
    );

    await runCase(
      name:
          'DB-08 rejects nullable Dio, fake offline fallback, port missing dispose, and adapter close()',
      verifier: 'verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart',
      files: {
        'lib/adapters/gateway/sample_bff_adapter.dart':
            'class SampleBffAdapter { SampleBffAdapter({Dio? dio}); final Dio? _dio = null; }\n',
        'lib/ports/sample_port.dart':
            'abstract interface class SamplePort { Stream<int> get events; }\n',
        'lib/adapters/database/sample_dao.dart':
            'class SampleDao { final StreamController<int> _c = StreamController<int>(); Future<void> close() => _c.close(); }\n',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'DB-08 allows required non-null Dio, dispose() on stream ports, and broadcast field controllers',
      verifier: 'verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart',
      files: {
        'lib/adapters/gateway/sample_bff_adapter.dart':
            'class SampleBffAdapter { SampleBffAdapter({required Dio dio}) : _dio = dio; final Dio _dio; }\n',
        'lib/ports/sample_port.dart':
            'abstract interface class SamplePort { Stream<int> get events; Future<void> dispose(); }\n',
        'lib/adapters/database/sample_dao.dart':
            'class SampleDao { final StreamController<int> _c = StreamController<int>.broadcast(); Future<void> dispose() => _c.close(); }\n',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'ARCH-11 rejects bespoke sealed *Result and non-sealed generic *Result<T> in ports/domain',
      verifier: 'verifications/tier1/arch/verify_canonical_result_pattern.dart',
      files: {
        'lib/domain/value_objects/result.dart':
            'final class ResultError {}\nsealed class Result<T> {}\nfinal class Ok<T> extends Result<T> {}\nfinal class Err<T> extends Result<T> {}\n',
        'lib/ports/sample_port.dart':
            'sealed class SampleLookupResult {}\nfinal class SampleResult<T> { final T? data; final String? error; SampleResult(this.data, this.error); }\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-11 allows canonical sealed Result<T> usage in ports/domain',
      verifier: 'verifications/tier1/arch/verify_canonical_result_pattern.dart',
      files: {
        'lib/domain/value_objects/result.dart':
            'final class ResultError {}\nsealed class Result<T> {}\nfinal class Ok<T> extends Result<T> {}\nfinal class Err<T> extends Result<T> {}\n',
        'lib/ports/sample_port.dart':
            'abstract interface class SamplePort { Future<Result<String>> lookup(); }\n',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'DB-09 rejects empty allTables, raw SQL in non-pragma DAOs, and *RepositoryImpl DAO wrappers',
      verifier: 'verifications/tier1/db/verify_drift_orm_and_dao_layering.dart',
      files: {
        'lib/adapters/database/app_database.dart':
            'class PosDatabase { Iterable<Object> get allTables => const <Object>[]; }\n',
        'lib/adapters/database/daos/sample_dao.dart':
            'class SampleDao { Future<void> fetch() async { await _db.customSelect("SELECT 1"); } }\n',
        'lib/adapters/database/sample_repository_adapter.dart':
            'class SampleRepositoryImpl implements SamplePort { SampleRepositoryImpl(this._dao); final SampleDao _dao; }\n',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'DB-09 allows @DriftDatabase, typed DAO queries, pragma raw SQL, and direct DAO implements Port',
      verifier: 'verifications/tier1/db/verify_drift_orm_and_dao_layering.dart',
      files: {
        'lib/adapters/database/app_database.dart':
            '@DriftDatabase(tables: <Type>[Orders])\nclass PosDatabase {}\n',
        'lib/adapters/database/daos/sample_dao.dart':
            'class SampleDao implements SamplePort { Future<void> fetch() async { await _db.select(_db.orders).get(); } }\n',
        'lib/adapters/database/daos/pragma_dao.dart':
            'class PragmaDao { Future<void> apply() async { await _db.customStatement("PRAGMA foreign_keys = ON"); } }\n',
      },
      expectPass: true,
    );

    await runCase(
      name:
          'STY-15 rejects missing toJson, static _require* helpers, missing _req<T>, and snake_case JSON keys',
      verifier: 'verifications/tier1/style/verify_entity_json_consistency.dart',
      files: {
        'lib/domain/entities/sample.dart':
            "class Sample {\n"
            "  const Sample({required this.itemId});\n"
            "  factory Sample.fromJson(Map<String, Object?> json) {\n"
            "    return Sample(itemId: _requireString(json, 'item_id'));\n"
            "  }\n"
            "  final String itemId;\n"
            "  static String _requireString(Map<String, Object?> json, String key) => json[key] as String;\n"
            "}\n",
      },
      expectPass: false,
    );
    await runCase(
      name:
          'STY-15 allows fromJson+toJson with top-level T _req<T> and camelCase keys, and pure in-memory entities',
      verifier: 'verifications/tier1/style/verify_entity_json_consistency.dart',
      files: {
        'lib/domain/entities/sample.dart':
            "class Sample {\n"
            "  const Sample({required this.itemId});\n"
            "  factory Sample.fromJson(Map<String, Object?> json) {\n"
            "    return Sample(itemId: _req<String>(json, 'itemId'));\n"
            "  }\n"
            "  final String itemId;\n"
            "  Map<String, Object?> toJson() => <String, Object?>{'itemId': itemId};\n"
            "}\n"
            "T _req<T>(Map<String, Object?> json, String key) {\n"
            "  final value = json[key];\n"
            "  if (value is T) return value;\n"
            "  throw FormatException('Missing or invalid \$key');\n"
            "}\n",
        'lib/domain/entities/in_memory.dart':
            "class InMemory {\n  const InMemory({required this.count});\n  final int count;\n}\n",
      },
      expectPass: true,
    );

    await runCase(
      name:
          'ARCH-12 rejects plain mutable AppRouteCoordinator and duplicated SessionContext fields',
      verifier: 'verifications/tier1/arch/verify_app_wide_change_notifier.dart',
      files: {
        'lib/core/routing/hosts/register_route_host.dart':
            'class AppRouteCoordinator {\n'
            '  ShiftSession? activeShift;\n'
            '  Operator? activeOperator;\n'
            '}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-12 allows ChangeNotifier coordinator delegating session fields to SessionContext',
      verifier: 'verifications/tier1/arch/verify_app_wide_change_notifier.dart',
      files: {
        'lib/core/routing/hosts/register_route_host.dart':
            'class AppRouteCoordinator extends ChangeNotifier {\n'
            '  final SessionContext sessionContext;\n'
            '  ShiftSession? get activeShift => sessionContext.activeShift;\n'
            '}\n',
        'lib/core/utils/session_context.dart': 'class SessionContext extends ChangeNotifier {}\n',
        'lib/core/routing/single_flight_nav_guard.dart':
            'class SingleFlightNavGuard extends ChangeNotifier {}\n',
      },
      expectPass: true,
    );
    await runCase(
      name: 'STY-16 rejects Random(), stray Random.secure(), and counter padLeft IDs in prod',
      verifier: 'verifications/tier1/style/verify_id_generation_policy.dart',
      files: {
        'lib/domain/entities/order.dart': 'final rng = Random();',
        'lib/adapters/gateway/order_adapter.dart': 'final rng = Random.secure();',
        'lib/adapters/gateway/receipt_adapter.dart':
            'String nextId(int n) => n.toString().padLeft(6, "0");',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-16 allows Uuid, key-store Random.secure(), and sandbox/simulated counters',
      verifier: 'verifications/tier1/style/verify_id_generation_policy.dart',
      files: {
        'lib/domain/fsm/idempotency_guard.dart': 'final id = Uuid().v7();',
        'lib/adapters/database/sqlcipher_key_store_adapter.dart': 'final rng = Random.secure();',
        'lib/adapters/gateway/sandbox_payment_gateway_adapter.dart':
            'String nextId(int n) => n.toString().padLeft(4, "0");',
        'lib/adapters/edc/simulated_hal_edc_adapter.dart':
            'String nextStan(int n) => n.toString().padLeft(6, "0");',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-21 rejects ScaffoldMessenger and SnackBar in lib/',
      verifier: 'verifications/tier1/ui/verify_toast_feedback.dart',
      files: {
        'lib/core/routing/a.dart':
            "void f(c) => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('hi')));\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-21 allows PosToast.show in lib/',
      verifier: 'verifications/tier1/ui/verify_toast_feedback.dart',
      files: {'lib/core/routing/a.dart': "void f(c) => PosToast.show(c, message: 'hi');\n"},
      expectPass: true,
    );

    await runCase(
      name: 'UI-22 rejects raw TextButton/IconButton/GestureDetector/InkWell in features',
      verifier: 'verifications/tier1/ui/verify_tap_target_primitives.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget w() => TextButton(onPressed: null, child: Text("x"));\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-22 allows PosTextButton/PosIconButton/PosPressable in features',
      verifier: 'verifications/tier1/ui/verify_tap_target_primitives.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget w() => PosTextButton(label: "x", onPressed: null);\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-23 rejects raw showGeneralDialog outside overlays',
      verifier: 'verifications/tier1/ui/verify_overlay_consistency.dart',
      files: {'lib/core/ui/shells/a.dart': 'void f(c) { showGeneralDialog(context: c); }\n'},
      expectPass: false,
    );
    await runCase(
      name: 'UI-23 allows PosModalSheet.present in shells',
      verifier: 'verifications/tier1/ui/verify_overlay_consistency.dart',
      files: {
        'lib/core/ui/shells/a.dart': 'void f(c) { PosModalSheet.present(context: c); }\n',
        'lib/core/ui/overlays/pos_modal_sheet.dart':
            'void f(c) { showGeneralDialog(context: c); }\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-24 rejects inline Spacing.tabletBreakpoint comparisons',
      verifier: 'verifications/tier1/ui/verify_responsive_breakpoint_helper.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'bool b(double w) => w >= Spacing.tabletBreakpoint;\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-24 allows PosResponsiveScaffold.isTabletWidth',
      verifier: 'verifications/tier1/ui/verify_responsive_breakpoint_helper.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'bool b(double w) => PosResponsiveScaffold.isTabletWidth(w);\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-25 rejects unprefixed core/ui file and pos_-prefixed feature file',
      verifier: 'verifications/tier1/ui/verify_ui_naming_conventions.dart',
      files: {
        'lib/core/ui/primitives/bad_chip.dart': 'class BadChip {}\n',
        'lib/features/pos_demo/presentation/widgets/pos_card.dart': 'class PosCard {}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-25 allows pos_-prefixed core/ui and unprefixed feature files',
      verifier: 'verifications/tier1/ui/verify_ui_naming_conventions.dart',
      files: {
        'lib/core/ui/primitives/pos_chip.dart': 'class PosChip {}\n',
        'lib/features/register/presentation/widgets/cart_panel.dart': 'class CartPanel {}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-13 rejects nested BlocProvider widgets',
      verifier: 'verifications/tier1/arch/verify_bloc_provider_composition.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget w(a, b, c) => BlocProvider.value(value: a, child: BlocProvider.value(value: b, child: c));\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-13 allows MultiBlocProvider',
      verifier: 'verifications/tier1/arch/verify_bloc_provider_composition.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            'Widget w(a, b, c) => MultiBlocProvider(providers: [BlocProvider.value(value: a), BlocProvider.value(value: b)], child: c);\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-14 rejects tenant import in core/feature and adapter import in tenants',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            "import 'package:pos/tenants/default/default_profile.dart';\n",
        'lib/tenants/demo/demo_profile.dart':
            "import 'package:pos/adapters/database/app_database.dart';\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-14 allows thin tenant manifest importing core theme and copy',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/core/tenants/pos_tenant_profile.dart':
            'final class PosTenantProfile { const PosTenantProfile({required this.enabledCapabilities}); final List<String> enabledCapabilities; }\n',
        'lib/tenants/demo/demo_profile.dart':
            "import 'package:pos/core/theme/pos_palette.dart';\nimport 'package:pos/core/copy/pos_copy.dart';\n",
      },
      expectPass: true,
    );
    await runCase(
      name: 'ARCH-14 rejects hasCapability branching and direct optional modal imports in routing',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/core/routing/hosts/register_route_host.dart':
            "import 'package:pos/features/register/presentation/widgets/sku_scanner_modal.dart';\n"
            "bool f(dynamic c) => c.hasCapability('sku_scanner');\n",
        'lib/features/register/presentation/screens/register_screen.dart':
            'class RegisterScreen { const RegisterScreen({this.showCouponBar = true}); final bool showCouponBar; }\n',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'ARCH-14 rejects capability in application/, UI import in application/, and non-declarative profile',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/features/register/application/foo_capability.dart':
            "import 'package:flutter/widgets.dart';\nclass FooCapability {}\n",
        'lib/core/tenants/pos_tenant_profile.dart':
            'final class PosTenantProfile { const PosTenantProfile({required this.enabledPaymentRails, this.headerOverrides = const {}}); final List<String> enabledPaymentRails; final Map<String, Object> headerOverrides; }\n',
        'lib/tenants/demo/demo_profile.dart':
            "import 'package:pos/core/capabilities/contracts/pos_capability.dart';\n",
        'lib/core/capabilities/context/register_capability_context.dart':
            'final class RegisterCapabilityContext { const RegisterCapabilityContext({this.onBookingCheckInCompleted}); final void Function()? onBookingCheckInCompleted; }\n',
        'lib/core/capabilities/sample_capability.dart':
            'abstract interface class SampleCapability {}\n',
      },
      expectPass: false,
    );
    await runCase(
      name:
          'ARCH-14 allows capability in capabilities/, PosCapability contract, and DI-bound tenant module',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/core/capabilities/contracts/pos_capability.dart':
            'abstract interface class PosCapability { String get id; }\n',
        'lib/core/capabilities/contracts/sample_capability.dart':
            "import 'package:pos/core/capabilities/contracts/pos_capability.dart';\nabstract interface class SampleCapability implements PosCapability {}\n",
        'lib/core/capabilities/context/register_capability_context.dart':
            'final class RegisterCapabilityContext { const RegisterCapabilityContext({this.onCheckoutRequested}); final void Function()? onCheckoutRequested; }\n',
        'lib/features/register/capabilities/sample_slot_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class SampleSlotCapability implements SampleCapability { @override String get id => 'sample'; }\n",
        'lib/core/tenants/pos_tenant_profile.dart':
            'final class PosTenantProfile { const PosTenantProfile({required this.enabledCapabilities}); final List<String> enabledCapabilities; }\n',
        'lib/tenants/demo/demo_module.dart':
            "import 'package:pos/core/capabilities/capability_registry.dart';\n",
        'lib/core/di/staging_di_registrar.dart':
            "import 'package:pos/tenants/demo/demo_module.dart';\n",
      },
      expectPass: true,
    );
    await runCase(
      name: 'ARCH-14 rejects unmirrored tenant feature files and mismatched capability id',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/features/register/capabilities/booking_lookup_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class BookingLookupCapability implements SampleCapability { @override String get id => 'booking_lookup'; }\n",
        'lib/tenants/demo/features/register/capabilities/demo_appointment_lookup_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class DemoAppointmentLookupCapability implements SampleCapability { @override String get id => 'demo_appointment_lookup'; }\n",
        'lib/tenants/demo/features/register/presentation/widgets/demo_appointment_lookup_modal.dart':
            'class DemoAppointmentLookupModal {}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-14 rejects tenant capability with id not matching filename stem',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/features/register/capabilities/booking_lookup_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class BookingLookupCapability implements SampleCapability { @override String get id => 'booking_lookup'; }\n",
        'lib/tenants/demo/features/register/capabilities/demo_booking_lookup_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class DemoBookingLookupCapability implements SampleCapability { @override String get id => 'demo_appointment_lookup'; }\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-14 allows strictly mirrored tenant plugin files with matching capability id',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/features/register/capabilities/booking_lookup_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class BookingLookupCapability implements SampleCapability { @override String get id => 'booking_lookup'; }\n",
        'lib/features/register/presentation/widgets/booking_lookup_modal.dart':
            'class BookingLookupModal {}\n',
        'lib/tenants/demo/features/register/capabilities/demo_booking_lookup_capability.dart':
            "import 'package:pos/core/capabilities/contracts/sample_capability.dart';\nfinal class DemoBookingLookupCapability implements SampleCapability { @override String get id => 'demo_booking_lookup'; }\n",
        'lib/tenants/demo/features/register/presentation/widgets/demo_booking_lookup_modal.dart':
            'class DemoBookingLookupModal {}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-17 rejects plain class without Equatable in *_state.dart',
      verifier: 'verifications/tier1/style/verify_state_class_conventions.dart',
      files: {'lib/features/boot_shift/presentation/bloc/a_state.dart': 'class AState {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-17 allows final class extending Equatable in *_state.dart',
      verifier: 'verifications/tier1/style/verify_state_class_conventions.dart',
      files: {
        'lib/features/boot_shift/presentation/bloc/a_state.dart':
            'final class AState extends Equatable {}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-18 rejects non-final entity without Equatable',
      verifier: 'verifications/tier1/style/verify_entity_conventions.dart',
      files: {'lib/domain/entities/a.dart': 'class A {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-18 allows final class extending Equatable in entities',
      verifier: 'verifications/tier1/style/verify_entity_conventions.dart',
      files: {'lib/domain/entities/a.dart': 'final class A extends Equatable {}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-07 scans tenant features',
      verifier: 'verifications/tier1/style/verify_no_late_or_bang.dart',
      files: {
        'lib/tenants/demo/features/register/capabilities/demo_a_capability.dart':
            r"""void f(String? a) { print(a!); }
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'DB-08 scans tenant adapters',
      verifier: 'verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart',
      files: {
        'lib/tenants/demo/adapters/gateway/demo_bff_adapter.dart':
            r"""class A { A(this._dio); final Dio? _dio; }
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'STY-18 scans tenant entities',
      verifier: 'verifications/tier1/style/verify_entity_conventions.dart',
      files: {
        'lib/tenants/demo/domain/entities/demo_a.dart': r"""class DemoA {}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-01 rejects tenant feature importing tenant adapter',
      verifier: 'verifications/tier1/arch/verify_layer_boundaries.dart',
      files: {
        'lib/tenants/demo/features/register/demo_a.dart':
            r"""import 'package:pos/tenants/demo/adapters/gateway/demo_b_adapter.dart';
""",
        'lib/tenants/demo/adapters/gateway/demo_b_adapter.dart': r"""class B {}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-02 rejects tenant port importing tenant feature',
      verifier: 'verifications/tier1/arch/verify_domain_purity.dart',
      files: {
        'lib/tenants/demo/ports/demo_a_port.dart':
            r"""import 'package:pos/tenants/demo/features/register/demo_b.dart';
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'FIN-06 guards tenant adapters',
      verifier: 'verifications/tier1/financial/verify_dual_clock_usage.dart',
      files: {
        'lib/tenants/demo/adapters/gateway/demo_a_adapter.dart': r"""final n = DateTime.now();
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-15 rejects contract without allowedAccessModes',
      verifier: 'verifications/tier1/arch/verify_capability_guest_access.dart',
      files: {
        'lib/core/capabilities/contracts/pos_capability.dart':
            r"""abstract interface class PosCapability { String get id; }
""",
        'lib/core/capabilities/capability_registry.dart':
            r"""bool f(PosCapability c, AccessMode m) => c.allowedAccessModes.contains(m);
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-15 rejects tenant capability without override',
      verifier: 'verifications/tier1/arch/verify_capability_guest_access.dart',
      files: {
        'lib/core/capabilities/contracts/pos_capability.dart':
            r"""abstract interface class PosCapability { String get id; Set<AccessMode> get allowedAccessModes; }
""",
        'lib/core/capabilities/capability_registry.dart':
            r"""bool f(PosCapability c, AccessMode m) => c.allowedAccessModes.contains(m);
""",
        'lib/tenants/demo/features/register/capabilities/demo_a_capability.dart': r"""class A {}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-15 rejects declared but unenforced access modes',
      verifier: 'verifications/tier1/arch/verify_capability_guest_access.dart',
      files: {
        'lib/core/capabilities/contracts/pos_capability.dart':
            r"""abstract interface class PosCapability { String get id; Set<AccessMode> get allowedAccessModes; }
""",
        'lib/tenants/demo/features/register/capabilities/demo_a_capability.dart':
            r"""class A { Set<AccessMode> get allowedAccessModes => const {}; }
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-15 allows declared and enforced access modes',
      verifier: 'verifications/tier1/arch/verify_capability_guest_access.dart',
      files: {
        'lib/core/capabilities/contracts/pos_capability.dart':
            r"""abstract interface class PosCapability { String get id; Set<AccessMode> get allowedAccessModes; }
""",
        'lib/core/capabilities/capability_registry.dart':
            r"""bool f(PosCapability c, AccessMode m) => c.allowedAccessModes.contains(m);
""",
        'lib/tenants/demo/features/register/capabilities/demo_a_capability.dart':
            r"""class A { Set<AccessMode> get allowedAccessModes => const {}; }
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-16 rejects default TENANT_ID',
      verifier: 'verifications/tier1/arch/verify_tenant_id_required.dart',
      files: {
        'lib/tenants/tenant_resolver.dart':
            r"""const t = String.fromEnvironment('TENANT_ID', defaultValue: 'default');
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-16 rejects default tenant in run.sh',
      verifier: 'verifications/tier1/arch/verify_tenant_id_required.dart',
      files: {
        'tools/run.sh': r"""resolve_env_tenant() {
  echo "default"
}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'ARCH-16 allows mandatory TENANT_ID',
      verifier: 'verifications/tier1/arch/verify_tenant_id_required.dart',
      files: {
        'lib/tenants/tenant_resolver.dart': r"""const t = String.fromEnvironment('TENANT_ID');
""",
        'tools/run.sh': r"""resolve_env_tenant() {
  echo "$val"
  echo "TENANT_ID is required" >&2
  return 1
}
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-19 rejects hardcoded route literal',
      verifier: 'verifications/tier1/arch/verify_route_constants.dart',
      files: {'lib/features/a/application/a.dart': "const r = '/checkout/cash';\n"},
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-19 allows literals in routes.dart',
      verifier: 'verifications/tier1/arch/verify_route_constants.dart',
      files: {'lib/core/routing/routes.dart': "const r = '/checkout/cash';\n"},
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-20 rejects concrete adapter registration',
      verifier: 'verifications/tier1/arch/verify_di_port_registration.dart',
      files: {'lib/core/di/a.dart': 'void f() => sl.registerSingleton<BffSyncAdapter>(a);\n'},
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-20 rejects adapter declared in a registrar',
      verifier: 'verifications/tier1/arch/verify_di_port_registration.dart',
      files: {'lib/core/di/a.dart': 'class A implements ProcessLifecyclePort {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-20 allows port registration',
      verifier: 'verifications/tier1/arch/verify_di_port_registration.dart',
      files: {'lib/core/di/a.dart': 'void f() => sl.registerSingleton<MasterDataSyncPort>(a);\n'},
      expectPass: true,
    );

    String mutated(String rel, String from, String to) {
      final source = File(rel).readAsStringSync();
      if (!source.contains(from)) {
        throw StateError('Self-test fixture text not found in $rel: $from');
      }
      return source.replaceFirst(from, to);
    }

    String original(String rel) => File(rel).readAsStringSync();

    const tokenGate = 'verifications/tier1/tokens/verify_token_resolver.dart';
    const tokensPath = 'lib/core/theme/tokens.dart';
    const palettePath = 'lib/core/theme/pos_palette.dart';
    const demoProfile = 'lib/tenants/demo/demo_profile.dart';
    const demoWidget = 'lib/tenants/demo/features/a/presentation/widgets/demo_a.dart';
    final tokenFiles = <String, String>{
      tokensPath: original(tokensPath),
      palettePath: original(palettePath),
    };
    await runCase(
      name: 'TOK-14 allows a tenant overriding existing tokens',
      verifier: tokenGate,
      files: {
        ...tokenFiles,
        'lib/main_a.dart':
            'void main() { PosTokenResolver.activate(p.tokens); runApp(PosApp()); }\n',
        demoProfile:
            'abstract final class DemoProfile {\n'
            '  static const PosTokenSet _tokens = PosTokenSet(\n'
            '    palette: PosPalette(primary: Color(0xFF112233)), spacing: PosSpacingScale(lg: 18));\n'
            '}\n',
        demoWidget: 'class DemoA { double get gap => Spacing.lg; }\n',
      },
      expectPass: true,
    );
    for (final (label, files) in <(String, Map<String, String>)>[
      (
        'a token fixed as const',
        {
          tokensPath: mutated(
            tokensPath,
            'static double get lg => PosTokenResolver.active.spacing.lg;',
            'static const double lg = 16;',
          ),
        },
      ),
      (
        'a token getter with its own value',
        {
          tokensPath: mutated(
            tokensPath,
            'static double get card => PosTokenResolver.active.radii.card;',
            'static double get card => 16;',
          ),
        },
      ),
      (
        'a token no class reads',
        {
          palettePath: mutated(
            palettePath,
            '  final Color primary;',
            '  final Color primary;\n  final Color accent;',
          ),
        },
      ),
      (
        'an entrypoint without activation',
        {'lib/main_a.dart': 'void main() => runApp(PosApp());\n'},
      ),
      (
        'activation after PosApp',
        {
          'lib/main_a.dart':
              'void main() { runApp(PosApp()); PosTokenResolver.activate(p.tokens); }\n',
        },
      ),
      (
        'activation outside entrypoints',
        {'lib/features/a.dart': 'void f() => PosTokenResolver.activate(t);\n'},
      ),
      ('overrides outside a tenant profile', {'lib/features/a.dart': 'const p = PosPalette();\n'}),
      (
        'a stored token value',
        {'lib/features/a.dart': 'class A { static final double gap = Spacing.lg; }\n'},
      ),
      (
        'a tenant color that is not a token',
        {demoProfile: 'class P {\n  static const Color accent = Color(0xFF112233);\n}\n'},
      ),
      (
        'a tenant size that is not a token',
        {demoWidget: 'class DemoA {\n  static const double cardGap = 18;\n}\n'},
      ),
      ('an untyped tenant token', {demoWidget: 'const slowFade = Duration(milliseconds: 900);\n'}),
      ('a tenant token class', {demoWidget: 'abstract final class DemoTokens {}\n'}),
      (
        'a tenant theme extension',
        {demoWidget: 'class DemoLook extends ThemeExtension<DemoLook> {}\n'},
      ),
    ]) {
      await runCase(
        name: 'TOK-14 rejects $label',
        verifier: tokenGate,
        files: {...tokenFiles, ...files},
        expectPass: false,
      );
    }

    const componentGate = 'verifications/tier1/arch/verify_tenant_component_interface.dart';
    const defaultCapability = 'lib/features/a/capabilities/badge_capability.dart';
    const defaultWidget = 'lib/features/a/presentation/widgets/badge_view.dart';
    const demoCapability = 'lib/tenants/demo/features/a/capabilities/demo_badge_capability.dart';
    const demoView = 'lib/tenants/demo/features/a/presentation/widgets/demo_badge_view.dart';
    const componentFiles = <String, String>{
      defaultCapability:
          "import 'package:pos/features/a/presentation/widgets/badge_view.dart';\n"
          'final class BadgeCapability implements BadgeSlot {\n'
          '  Widget buildBadge(BuildContext c, String label) => BadgeView(label: label);\n}\n',
      defaultWidget:
          'class BadgeView extends StatelessWidget {\n'
          '  const BadgeView({required this.label, super.key, this.count});\n'
          '  final String label;\n  final int? count;\n}\n',
      demoCapability:
          "import 'package:pos/tenants/demo/features/a/presentation/widgets/demo_badge_view.dart';\n"
          'final class DemoBadgeCapability implements BadgeSlot {\n'
          '  Widget buildBadge(BuildContext c, String label) => DemoBadgeView(label: label);\n}\n',
      demoView:
          'class DemoBadgeView extends StatelessWidget {\n'
          '  const DemoBadgeView({required this.label, super.key, this.count});\n'
          '  final String label;\n  final int? count;\n}\n',
    };
    await runCase(
      name: 'ARCH-21 allows a tenant component with the default interface',
      verifier: componentGate,
      files: componentFiles,
      expectPass: true,
    );
    for (final (label, rel, from, to) in const <(String, String, String, String)>[
      ('another contract', demoCapability, 'BadgeSlot', 'OtherSlot'),
      ('an extra contract', demoCapability, 'BadgeSlot', 'BadgeSlot, OtherSlot'),
      ('a missing input', demoView, ', this.count', ''),
      ('an extra input', demoView, 'this.count', 'this.count, this.accent'),
      ('a changed input type', demoView, 'int? count', 'String? count'),
      ('a changed required input', demoView, 'required this.label', 'this.label'),
      ('a widget with no default', demoView, 'DemoBadgeView', 'DemoRibbon'),
    ]) {
      final files = {...componentFiles}..update(rel, (source) => source.replaceAll(from, to));
      if (label == 'a widget with no default') {
        files.update(demoCapability, (source) => source.replaceAll(from, to));
      }
      await runCase(
        name: 'ARCH-21 rejects $label',
        verifier: componentGate,
        files: files,
        expectPass: false,
      );
    }
    await runCase(
      name: 'ARCH-21 rejects a tenant component with no default',
      verifier: componentGate,
      files: {...componentFiles}..remove(defaultCapability),
      expectPass: false,
    );

    await runCase(
      name: 'STY-19 rejects enum without fromWireValue',
      verifier: 'verifications/tier1/style/verify_enum_wire_serialization.dart',
      files: {'lib/domain/enums/a.dart': "enum A {\n  b;\n\n  final String wireValue;\n}\n"},
      expectPass: false,
    );
    await runCase(
      name: 'STY-19 allows the wireValue pair',
      verifier: 'verifications/tier1/style/verify_enum_wire_serialization.dart',
      files: {
        'lib/domain/enums/a.dart':
            "enum A {\n  b;\n\n  final String wireValue;\n\n  static A fromWireValue(String v) => b;\n}\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-20 rejects unprefixed BLoC event',
      verifier: 'verifications/tier1/style/verify_bloc_event_naming.dart',
      files: {
        'lib/features/a/presentation/bloc/a_event.dart':
            'sealed class CartEvent {}\nfinal class ItemAdded extends CartEvent {}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-20 allows prefixed BLoC event',
      verifier: 'verifications/tier1/style/verify_bloc_event_naming.dart',
      files: {
        'lib/features/a/presentation/bloc/a_event.dart':
            'sealed class CartEvent {}\nfinal class CartItemAdded extends CartEvent {}\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-21 rejects private-constructor static class',
      verifier: 'verifications/tier1/style/verify_static_only_class_declaration.dart',
      files: {'lib/a.dart': 'final class A {\n  const A._();\n\n  static const int b = 1;\n}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-21 allows abstract final static class',
      verifier: 'verifications/tier1/style/verify_static_only_class_declaration.dart',
      files: {'lib/a.dart': 'abstract final class A {\n  static const int b = 1;\n}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-22 rejects plain application class',
      verifier: 'verifications/tier1/style/verify_application_class_modifiers.dart',
      files: {'lib/features/a/application/a.dart': 'class A {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-22 allows final application class',
      verifier: 'verifications/tier1/style/verify_application_class_modifiers.dart',
      files: {'lib/features/a/application/a.dart': 'final class A {}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'TOK-13 rejects inline shadow',
      verifier: 'verifications/tier1/tokens/verify_motion_and_shadow_tokens.dart',
      files: {'lib/core/ui/overlays/a.dart': 'final s = BoxShadow(blurRadius: 1);\n'},
      expectPass: false,
    );
    await runCase(
      name: 'TOK-13 rejects raw transition duration',
      verifier: 'verifications/tier1/tokens/verify_motion_and_shadow_tokens.dart',
      files: {
        'lib/features/a/presentation/widgets/a.dart':
            'final a = A(duration: const Duration(milliseconds: 1));\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-13 rejects ListenableBuilder',
      verifier: 'verifications/tier1/tokens/verify_motion_and_shadow_tokens.dart',
      files: {'lib/a.dart': 'final w = ListenableBuilder(listenable: l);\n'},
      expectPass: false,
    );
    await runCase(
      name: 'TOK-13 allows tokens',
      verifier: 'verifications/tier1/tokens/verify_motion_and_shadow_tokens.dart',
      files: {
        'lib/features/a/presentation/widgets/a.dart':
            'final a = AnimatedBuilder(animation: l, duration: Motion.rowFlash);\n',
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-23 rejects hand-rolled time padding',
      verifier: 'verifications/tier1/style/verify_shared_formatting.dart',
      files: {'lib/features/a.dart': "final t = h.toString().padLeft(2, '0');\n"},
      expectPass: false,
    );
    await runCase(
      name: 'STY-23 allows padding in core utils',
      verifier: 'verifications/tier1/style/verify_shared_formatting.dart',
      files: {'lib/core/utils/a.dart': "final t = h.toString().padLeft(2, '0');\n"},
      expectPass: true,
    );

    await runCase(
      name: 'UI-28 rejects a screen under widgets',
      verifier: 'verifications/tier1/ui/verify_screen_file_placement.dart',
      files: {'lib/features/a/presentation/widgets/a_screen.dart': 'final class A {}\n'},
      expectPass: false,
    );
    await runCase(
      name: 'UI-28 allows a screen under screens',
      verifier: 'verifications/tier1/ui/verify_screen_file_placement.dart',
      files: {'lib/features/a/presentation/screens/a_screen.dart': 'final class A {}\n'},
      expectPass: true,
    );

    await runCase(
      name: 'STY-24 rejects a _build helper',
      verifier: 'verifications/tier1/style/verify_widget_decomposition.dart',
      files: {'lib/a.dart': 'Widget _buildRow() => w;\n'},
      expectPass: false,
    );
    await runCase(
      name: 'STY-24 rejects a part file',
      verifier: 'verifications/tier1/style/verify_widget_decomposition.dart',
      files: {'lib/a.dart': "part 'b.dart';\n"},
      expectPass: false,
    );
    await runCase(
      name: 'STY-24 allows transitions and generated parts',
      verifier: 'verifications/tier1/style/verify_widget_decomposition.dart',
      files: {
        'lib/a.dart': "part 'a.g.dart';\nWidget _buildTransition(Animation<double> a) => w;\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'FIN-11 rejects negative amount coerced to zero',
      verifier: 'verifications/tier1/financial/verify_strict_payload_parsing.dart',
      files: {
        'lib/domain/entities/a.dart': r"""final p = Money(priceMinor >= 0 ? priceMinor : 0);
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'FIN-11 rejects dropped malformed entries in tenant adapters',
      verifier: 'verifications/tier1/financial/verify_strict_payload_parsing.dart',
      files: {
        'lib/tenants/demo/adapters/gateway/demo_bff_adapter.dart':
            r"""final a = raw.whereType<Map<Object?, Object?>>();
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'FIN-11 allows rejecting negative amounts',
      verifier: 'verifications/tier1/financial/verify_strict_payload_parsing.dart',
      files: {
        'lib/domain/entities/a.dart':
            r"""void f(int priceMinor) { if (priceMinor < 0) throw const FormatException('x'); }
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded currency code',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''final a = "IDR";'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded currency symbol',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''String f(int x) => "Rp $x";'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded dollar price',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''final a = "\$10";'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded tax label',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/core/copy/strings/a.dart': r'''final a = "VAT 11%";'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded Indonesian tax label',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/core/copy/strings/a.dart': r'''final a = "PPN 11%";'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded VAT rate',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''const int vatBps = 1100;'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 allows numbers on names that only contain the letters vat',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''const int elevation = 2;'''},
      expectPass: true,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded tax rate',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''const int taxBasisPoints = 1100;'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded cash suggestions',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''const quickCashMinor = <int>[1000, 2000];'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded offline limit',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {
        'lib/features/a/domain/a.dart': r'''const int offlineMaxSingleTicketMinor = 500000;''',
      },
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects currency fallback',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/features/a/domain/a.dart': r'''final c = config?.currency ?? other;'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects settings built outside storage',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {
        'lib/tenants/demo/demo_module.dart': r'''final t = TaxRule(label: l, basisPoints: b);''',
      },
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects app without the settings gate',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'lib/core/ui/app.dart': r'''class PosApp { Object build() => Router(); }'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects mock store without money settings',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {
        'tools/mockoon/bff_mockoon.json':
            r'''{"routes":[{"endpoint":"v1/terminal/config","responses":[{"label":"Demo","body":"{\"storeName\":\"Demo\"}"}]}]}''',
      },
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 rejects hardcoded simulator currency',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {'tools/simulator/public/a.html': r'''<p>Rp 0</p>'''},
      expectPass: false,
    );

    await runCase(
      name: 'FIN-12 allows money from the store settings',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {
        'lib/features/a/domain/a.dart':
            r'''String f(StoreMoneySettings s, int taxMinor) => MoneyFormatter.format(taxMinor, s.currency);''',
        'lib/domain/entities/store_money_settings.dart':
            r'''StoreMoneySettings parse(Object j) => StoreMoneySettings(tax: TaxRule(label: a, basisPoints: b));''',
        'lib/core/ui/app.dart':
            r'''class PosApp { Object build() => StoreSettingsGate(child: c); }''',
        'tools/mockoon/bff_mockoon.json':
            r'''{"routes":[{"endpoint":"v1/terminal/config","responses":[{"label":"Demo","body":"{\"moneySettings\":{\"currency\":{\"code\":\"USD\"},\"tax\":{\"label\":\"Tax\"},\"cashRoundingStepMinor\":5}}"}]}]}''',
        'tools/simulator/public/a.html': r'''<p data-money-units="1"></p>''',
      },
      expectPass: true,
    );

    await runCase(
      name: 'ARCH-05 rejects any inline tax rate',
      verifier: 'verifications/tier1/arch/verify_no_logic_in_widgets.dart',
      files: {'lib/features/a/presentation/a_screen.dart': r'''final t = subtotal * 0.0825;'''},
      expectPass: false,
    );

    await runCase(
      name: 'UI-15 rejects hardcoded dollar prices',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {'lib/features/a/presentation/widgets/a.dart': r'''final p = Text("\$4.00");'''},
      expectPass: false,
    );

    await runCase(
      name: 'DB-10 rejects raw DioException message',
      verifier: 'verifications/tier1/db/verify_bff_error_copy.dart',
      files: {
        'lib/tenants/demo/adapters/gateway/demo_bff_adapter.dart':
            r"""void f() { try { g(); } on DioException catch (e) { if (a) { h(); } r(e.message ?? 'x'); } }
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'DB-10 allows plain copy',
      verifier: 'verifications/tier1/db/verify_bff_error_copy.dart',
      files: {
        'lib/adapters/gateway/a_bff_adapter.dart':
            r"""void f() { try { g(); } on DioException catch (e) { r(e.response, 'Try again.'); } on FormatException catch (e) { r(e.message); } }
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-26 rejects E2E key without a payment rail',
      verifier: 'verifications/tier1/ui/verify_tender_key_consistency.dart',
      files: {
        'lib/features/payment_execution/capabilities/cash_rail_capability.dart':
            r"""final class C implements PaymentRailCapability { String get id => 'rail_cash'; }
""",
        'test_e2e/a_test.dart': r"""final k = 'tender-option-cash';
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'UI-26 allows E2E key of a real payment rail',
      verifier: 'verifications/tier1/ui/verify_tender_key_consistency.dart',
      files: {
        'lib/features/payment_execution/capabilities/cash_rail_capability.dart':
            r"""final class C implements PaymentRailCapability { String get id => 'rail_cash'; }
""",
        'test_e2e/a_test.dart': r"""final k = 'tender-option-rail_cash';
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'UI-27 rejects hardcoded text in feature presentation',
      verifier: 'verifications/tier1/ui/verify_localized_copy.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            "Widget w() => const Text('Add to cart');\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-27 rejects a hardcoded label with an interpolated value in routing',
      verifier: 'verifications/tier1/ui/verify_localized_copy.dart',
      files: {'lib/core/routing/hosts/a.dart': "String f(int n) => 'Items: \$n';\n"},
      expectPass: false,
    );
    await runCase(
      name: 'UI-27 allows strings, keys, brand terms, and the staging console',
      verifier: 'verifications/tier1/ui/verify_localized_copy.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart':
            "Widget w(c) => Text(c.strings.register.add, key: const ValueKey<String>('Add Key'));\n"
            "const rail = 'QRIS';\n",
        'lib/features/chaos_console/presentation/widgets/b.dart':
            "Widget w() => const Text('Inject Fault Now');\n",
      },
      expectPass: true,
    );

    await runCase(
      name: 'SEC-03 rejects hardcoded secret argument',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""final b = B(overrideSigningSecret: 'staging-override-secret');
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'SEC-03 allows injected secret and UI copy',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart':
            r"""final b = B(overrideSigningSecret: config.secret, passwordLabel: 'Password');
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'SEC-03 rejects bearer token literal',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""
final h = {'Authorization': 'Bearer abc123def456'};
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'SEC-03 rejects bearer token split across literals',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""
final h = 'Bearer '
    'abc123def456';
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'SEC-03 rejects credential header literal on the next line',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""
final h = {'X-Api-Key':
    'abc123def456'};
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'SEC-03 rejects credential header assignment',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""
void f(h) => h['Authorization'] = 'abc123def456';
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'SEC-03 rejects access token literal',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""
const accessToken = 'abc123def456';
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'SEC-03 allows runtime bearer token',
      verifier: 'verifications/tier1/security/verify_no_hardcoded_secrets.dart',
      files: {
        'lib/a.dart': r"""
final h = {'Authorization': 'Bearer $token'};
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'DB-09 rejects CustomExpression',
      verifier: 'verifications/tier1/db/verify_drift_orm_and_dao_layering.dart',
      files: {
        'lib/adapters/database/daos/a_dao.dart': r"""
class ADao { final e = CustomExpression<bool>("note = '$note'"); }
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'DB-09 rejects raw executor calls outside DAOs',
      verifier: 'verifications/tier1/db/verify_drift_orm_and_dao_layering.dart',
      files: {
        'lib/adapters/gateway/a.dart': r"""
void f(db) => db.executor.runSelect('SELECT 1', const []);
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'DB-09 allows typed Drift expression',
      verifier: 'verifications/tier1/db/verify_drift_orm_and_dao_layering.dart',
      files: {
        'lib/adapters/database/daos/a_dao.dart': r"""
class ADao { Object f(t, String note) => t.note.equals(note); }
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-10 rejects catch-all returning 0',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/features/a/application/a.dart': r"""
Future<int> a() async {
  try {
    return await b();
  } on Object {
    return 0;
  }
}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'STY-10 rejects logged catch-all returning an empty list',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/features/a/application/a.dart': r"""
Future<int> a() async {
  try {
    return await b();
  } catch (e) {
    log('$e');
    return const <int>[];
  }
}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'STY-10 rejects typed catch hiding a database error',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/adapters/database/daos/a_dao.dart': r"""
Future<int> a() async {
  try {
    return await b();
  } on SqliteException {
    return 0;
  }
}
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'STY-10 rejects catchError in database code',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/adapters/database/daos/a_dao.dart': r"""
Future<int> a() => b().catchError((_) => 0);
""",
      },
      expectPass: false,
    );

    await runCase(
      name: 'STY-10 allows typed fallback outside the database',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/adapters/edc/a.dart': r"""
Future<int> a() async {
  try {
    return await b();
  } on MissingPluginException {
    return 0;
  }
}
""",
      },
      expectPass: true,
    );

    await runCase(
      name: 'STY-10 allows database rethrow',
      verifier: 'verifications/tier1/style/verify_error_handling_hygiene.dart',
      files: {
        'lib/adapters/database/daos/a_dao.dart': r"""
Future<int> a() async {
  try {
    return await b();
  } on Object {
    log('failed');
    rethrow;
  }
}
""",
      },
      expectPass: true,
    );
    await runCase(
      name: 'DB-02 rejects variant: real saga path',
      verifier: 'verifications/tier1/db/verify_wal_before_io.dart',
      files: {
        'lib/features/payment_execution/application/checkout_saga_leg_executor.dart': r'''
void f(){
 _paymentGateway.authorize(1);
 _walRepository.persistLeg(1);
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-09 rejects variant: executeVoid originalAmountMinor',
      verifier: 'verifications/tier1/financial/verify_positive_monetary_guards.dart',
      files: {
        'lib/features/supervisor_console/application/e.dart': r'''
void executeVoid({required int originalAmountMinor}) {}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-09 rejects variant: new method/feature',
      verifier: 'verifications/tier1/financial/verify_positive_monetary_guards.dart',
      files: {
        'lib/features/payment_execution/application/e.dart': r'''
void captureDeposit({required int amountMinor}) {}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-08 rejects variant: renamed set',
      verifier: 'verifications/tier1/security/verify_uuid_case_normalization.dart',
      files: {
        'lib/domain/a.dart': r'''
final r = RegExp('a', caseSensitive: false);
bool f(k) => _seenIds.contains(k);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-08 rejects variant: one lookup unnormalized',
      verifier: 'verifications/tier1/security/verify_uuid_case_normalization.dart',
      files: {
        'lib/domain/a.dart': r'''
final r = RegExp('a', caseSensitive: false);
bool g(k) => _usedKeys.contains(k.toLowerCase());
bool f(k) => _usedKeys.contains(k);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-12 rejects variant: other helper name',
      verifier: 'verifications/tier1/style/verify_single_idempotency_resolution.dart',
      files: {
        'lib/adapters/gateway/a.dart': r'''
final b = {'idempotencyKey': _mintKey(k)};
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-08 rejects variant: +=',
      verifier: 'verifications/tier1/financial/verify_variance_abs_aggregation.dart',
      files: {
        'lib/features/supervisor_console/application/a.dart': r'''
void f(){ for (final x in r) { t += x.varianceMinor; } }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-07 rejects variant: second unlocked flag',
      verifier: 'verifications/tier1/security/verify_chaos_release_lock.dart',
      files: {
        'lib/a.dart': r'''
const a = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');
const b = bool.fromEnvironment('ENABLE_CHAOS');
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-07 rejects variant: variable renamed',
      verifier: 'verifications/tier1/db/verify_read_before_write_tx.dart',
      files: {
        'lib/adapters/database/daos/a.dart': r'''
Future<int> resumeOrder() async {
 await _insertOrder();
 if (target == null) return 1;
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-07 rejects variant: no check at all',
      verifier: 'verifications/tier1/db/verify_read_before_write_tx.dart',
      files: {
        'lib/adapters/database/daos/a.dart': r'''
Future<int> resumeOrder() async {
 await _insertOrder();
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-08 rejects variant: register feature',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': r'''
final t = 'WAL write failed';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-08 rejects variant: copy files',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/core/copy/strings/a_strings_en.dart': r'''
final t = 'WAL write failed';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-08 rejects variant: Leg 1/webhook',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/features/payment_execution/presentation/widgets/a.dart': r'''
final t = 'Leg 1 webhook from gateway';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-14 rejects variant: new flag',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': r'''
final showLoyaltyBar = true;
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-14 rejects variant: new modal import',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/core/routing/a.dart': r'''
import 'package:pos/features/register/presentation/widgets/loyalty_modal.dart';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-14 rejects variant: new callback',
      verifier: 'verifications/tier1/arch/verify_tenant_and_capability_boundaries.dart',
      files: {
        'lib/core/capabilities/context/register_capability_context.dart': r'''
final onLoyaltyRedeemed = 1;
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-06 rejects variant: secondary button',
      verifier: 'verifications/tier1/tokens/verify_touch_targets.dart',
      files: {
        'lib/core/ui/primitives/pos_secondary_button.dart': r'''
final x = B(minHeight: 30);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-06 rejects variant: unrelated tall value',
      verifier: 'verifications/tier1/tokens/verify_touch_targets.dart',
      files: {
        'lib/core/ui/primitives/pos_primary_button.dart': r'''
final x = B(minHeight: 30);
final y = S(height: 60);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-10 rejects variant: pos_text_button',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/core/ui/primitives/pos_text_button.dart': r'''
final x = PosTypography.bodyMd;
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-10 rejects variant: pos_count_badge',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/core/ui/primitives/pos_count_badge.dart': r'''
final x = PosTypography.displayLg;
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-04 rejects variant: pos_qty_stepper',
      verifier: 'verifications/tier1/tokens/verify_tabular_numerals.dart',
      files: {
        'lib/core/ui/primitives/pos_qty_stepper.dart': r'''
final x = 1;
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-05 rejects variant: other entity',
      verifier: 'verifications/tier1/security/verify_production_stub_scan.dart',
      files: {
        'lib/domain/entities/e.dart': 'final class TerminalConfig {}\n',
        'lib/adapters/gateway/a.dart': r'''
final x = const TerminalConfig(a: 1);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-15 rejects variant: other entity',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'lib/domain/entities/e.dart': 'final class RefundRecord {}\n',
        'lib/features/register/presentation/widgets/a.dart': r'''
final x = RefundRecord(a: 1);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-15 rejects variant: other sample name',
      verifier: 'verifications/tier1/ui/verify_no_hardcoded_dynamic_data.dart',
      files: {
        'tools/mockoon/bff_mockoon.json': '{"name": "Es Teh Manis"}',
        'lib/features/register/presentation/widgets/a.dart': r'''
final x = 'Es Teh Manis';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'TOK-02 rejects variant: core/ui',
      verifier: 'verifications/tier1/tokens/verify_no_hardcoded_radii.dart',
      files: {
        'lib/core/ui/primitives/pos_a.dart': r'''
final x = BorderRadius.circular(12);
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-20 rejects variant: switch expr',
      verifier: 'verifications/tier1/ui/verify_mode_policy_boundary.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': r'''
final x = switch (m) { AccessMode.selfCheckout => 1, AccessMode.cashierAdmin => 2 };
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-02 rejects variant: other names',
      verifier: 'verifications/tier1/security/verify_no_raw_pan_logs.dart',
      files: {
        'lib/a.dart': r'''
void f(){ debugPrint('c $primaryAccountNumber $trackData'); }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'SEC-02 rejects variant: multi-line',
      verifier: 'verifications/tier1/security/verify_no_raw_pan_logs.dart',
      files: {
        'lib/a.dart': r'''
void f(){ log(
 'c $cardNumber',
); }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-12 rejects variant: LanguageSession',
      verifier: 'verifications/tier1/arch/verify_app_wide_change_notifier.dart',
      files: {
        'lib/core/utils/a.dart': r'''
class LanguageSession {}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-02 rejects variant: http',
      verifier: 'verifications/tier1/arch/verify_domain_purity.dart',
      files: {
        'lib/domain/a.dart': r'''
import 'package:http/http.dart';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-02 rejects variant: dart:ui',
      verifier: 'verifications/tier1/arch/verify_domain_purity.dart',
      files: {
        'lib/domain/a.dart': r'''
import 'dart:ui';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-02 rejects variant: core/theme',
      verifier: 'verifications/tier1/arch/verify_domain_purity.dart',
      files: {
        'lib/domain/a.dart': r'''
import 'package:pos/core/theme/tokens.dart';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-17 rejects variant: nullable elsewhere',
      verifier: 'verifications/tier1/ui/verify_modal_barrier_dismissible.dart',
      files: {
        'lib/core/ui/overlays/pos_slide_over_drawer.dart': r'''
void f({bool? barrierDismissible,}){}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-08 rejects variant: cloud_bff_gateway_adapter',
      verifier: 'verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart',
      files: {
        'lib/adapters/gateway/cloud_bff_gateway_adapter.dart': r'''
class A { final Dio? _dio; }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-08 rejects variant: Dio? _client',
      verifier: 'verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart',
      files: {
        'lib/adapters/gateway/x_bff_adapter.dart': r'''
class A { final Dio? _client; }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-10 rejects variant: cloud_bff_gateway_adapter',
      verifier: 'verifications/tier1/db/verify_bff_error_copy.dart',
      files: {
        'lib/adapters/gateway/cloud_bff_gateway_adapter.dart': r'''
void f(){ try {} on DioException catch (e) { g(e.message); } }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-12 rejects variant: BRL',
      verifier: 'verifications/tier1/financial/verify_store_money_source.dart',
      files: {
        'lib/a.dart': r'''
final x = 'BRL';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-27 rejects variant: allowlisted cart_bloc',
      verifier: 'verifications/tier1/ui/verify_localized_copy.dart',
      files: {
        'lib/features/register/presentation/bloc/cart_bloc.dart': r'''
final x = 'Could not add this item';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-07 rejects variant: PosTextField',
      verifier: 'verifications/tier1/ui/verify_form_field_key_stability.dart',
      files: {
        'lib/features/register/presentation/widgets/a.dart': r'''
final x = PosTextField(key: ValueKey(amount), initialValue: 'a');
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-07 rejects variant: other volatile name',
      verifier: 'verifications/tier1/ui/verify_form_field_key_stability.dart',
      files: {
        'lib/core/ui/primitives/pos_a.dart': r'''
final x = TextFormField(key: ValueKey(price), initialValue: 'a');
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-13 rejects variant: long create',
      verifier: 'verifications/tier1/arch/verify_bloc_provider_composition.dart',
      files: {
        'lib/a.dart': r'''
final x = BlocProvider(create: (c) => B(argument0: value0, argument1: value1, argument2: value2, argument3: value3, argument4: value4, argument5: value5, argument6: value6, argument7: value7, argument8: value8, argument9: value9, argument10: value10, argument11: value11), child: BlocProvider(create: g));
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'STY-13 rejects variant: trailing comment',
      verifier: 'verifications/tier1/style/verify_no_inline_comments.dart',
      files: {
        'lib/a.dart': r'''
final x = 1; // note
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-10 rejects variant: setState main_production',
      verifier: 'verifications/tier1/arch/verify_bloc_only_state_management.dart',
      files: {
        'lib/main_production.dart': r'''
void f(){ setState(() {}); }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-08 rejects variant: differently named client is nullable',
      verifier: 'verifications/tier1/db/verify_adapter_stream_and_bff_hygiene.dart',
      files: {
        'lib/adapters/edc/a_adapter.dart': r'''
class A { final Dio? _client; }
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'UI-08 rejects variant: settlement wording in tenant copy',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/tenants/demo/copy/a.dart': r'''
final t = 'Bank settlement total';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-03 rejects variant: unlisted package',
      verifier: 'verifications/tier1/arch/verify_primitive_isolation.dart',
      files: {
        'lib/core/ui/primitives/pos_a.dart': r'''
import 'package:http/http.dart';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-08 rejects variant: missing guarded path',
      verifier: 'verifications/tier1/arch/verify_agents_md_drift.dart',
      files: {
        'AGENTS.md': r'''
x
''',
        'verifications/tier1/a/verify_a.dart': r'''
const p = 'lib/core/gone.dart';
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-08 rejects variant: dead trigger',
      verifier: 'verifications/tier1/arch/verify_agents_md_drift.dart',
      files: {
        'AGENTS.md': r'''
x
''',
        'verifications/checklists/a.yaml': r'''
aspect: a
path_triggers:
  - "lib/gone/**"
criteria:

''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'DB-02 allows variant: save before charge',
      verifier: 'verifications/tier1/db/verify_wal_before_io.dart',
      files: {
        'lib/features/a/application/a.dart': r'''
Future<void> f() async {
  await walRepository.commitOrderAndLegs(o);
  await paymentGateway.createQris(r);
}
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'FIN-09 allows variant: requirePositive guard',
      verifier: 'verifications/tier1/financial/verify_positive_monetary_guards.dart',
      files: {
        'lib/domain/financial/a.dart': r'''
void capture(Money amountMinor) {
  requirePositive(amountMinor, 'amountMinor');
}
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'SEC-02 allows variant: sanitized log',
      verifier: 'verifications/tier1/security/verify_no_raw_pan_logs.dart',
      files: {
        'lib/a.dart': r'''
void f() {
  log(
    PanMasker.sanitize('c $cardNumber'),
  );
}
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'SEC-07 allows variant: locked flag',
      verifier: 'verifications/tier1/security/verify_chaos_release_lock.dart',
      files: {
        'lib/a.dart': r'''
const a = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'STY-13 allows variant: slashes inside a string',
      verifier: 'verifications/tier1/style/verify_no_inline_comments.dart',
      files: {
        'lib/a.dart': r'''
final a = 'https://a.test';
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'UI-07 allows variant: key from an ID',
      verifier: 'verifications/tier1/ui/verify_form_field_key_stability.dart',
      files: {
        'lib/a.dart': r'''
final x = PosTextField(key: ValueKey(item.id), initialValue: 'a');
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'UI-08 allows variant: technical word in a key',
      verifier: 'verifications/tier1/ui/verify_tablet_taste_and_copy.dart',
      files: {
        'lib/features/a/presentation/widgets/a.dart': r'''
final k = ValueKey<String>('settlement-row');
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'TOK-10 allows variant: hero badge',
      verifier: 'verifications/tier1/tokens/verify_typography_pairings.dart',
      files: {
        'lib/core/ui/primitives/pos_a_badge.dart': r'''
final s = switch (z) { Z.md => PosTypography.labelSm, Z.hero => PosTypography.displayLg };
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'SEC-05 allows variant: empty const list',
      verifier: 'verifications/tier1/security/verify_production_stub_scan.dart',
      files: {
        'lib/adapters/gateway/a.dart': r'''
final x = const <Booking>[];
''',
      },
      expectPass: true,
    );

    for (final surface in const <String>[
      'DecoratedBox',
      'Container',
      'Material',
      'PosSurfaceCard',
    ]) {
      await runCase(
        name: 'UI-18 rejects $surface inside PosFocusScopedKeyboardPadding',
        verifier: 'verifications/tier1/ui/verify_keyboard_inset_surface_integrity.dart',
        files: {
          'lib/features/a/presentation/widgets/a.dart':
              'final x = PosFocusScopedKeyboardPadding(padding: f(1), child: $surface(a: 1));\n',
        },
        expectPass: false,
      );
    }
    await runCase(
      name: 'DB-02 rejects a charge whose caller does not save first',
      verifier: 'verifications/tier1/db/verify_wal_before_io.dart',
      files: {
        'lib/features/a/application/a.dart':
            'Future<void> run() async {\n  await _charge();\n}\n'
            'Future<void> _charge() async {\n  await edcDriver.requestPayment(r);\n}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a cancel that never reaches the bank',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._pay) { on<PayCancelled>(_onCancelled); }
  final PaymentGatewayPort _pay;
  Future<void> run() async { await _pay.authorize(r); }
  Future<void> _onCancelled(E e, F f) async { emit(s); }
  Future<void> close() { _pay.voidPayment(id); return super.close(); }
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects leaving the screen without cancelling',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._pay) { on<PayCancelled>(_onCancelled); }
  final PaymentGatewayPort _pay;
  Future<void> run() async { await _pay.authorize(r); }
  Future<void> _onCancelled(E e, F f) async { await _pay.voidPayment(id); }
  Future<void> close() {  return super.close(); }
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a timer cancel as a payment cancel',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._pay) { on<PayCancelled>(_onCancelled); }
  final PaymentGatewayPort _pay;
  Future<void> run() async { await _pay.authorize(r); }
  Future<void> _onCancelled(E e, F f) async { _timer?.cancel(); }
  Future<void> close() { _timer?.cancel(); return super.close(); }
}
''',
        'lib/domain/ledger/canceller.dart': r'''
class Canceller {
  Canceller(this._gateway);
  final PaymentGatewayPort _gateway;
  Future<void> cancel() => _gateway.voidPayment(id);
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a card sale left open on close',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class CardBloc extends Bloc<E, S> {
  CardBloc(this._edc) { on<CardCancelled>((e, f) => _edc.cancelActiveSale()); }
  final EdcDriverPort _edc;
  void run() { _edc.startSale(r); }
  Future<void> close() { _timer?.cancel(); return super.close(); }
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a cancel button that only changes the screen',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/core/routing/hosts/pay_host.dart': r'''
class H { H(this.p); final PaymentGatewayPort p;
  Widget build(c) => PayScreen(onCancel: () => c.go(Routes.register));
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a named cancel function that only changes the screen',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/core/routing/hosts/pay_host.dart': r'''
class H { H(this.p); final PaymentGatewayPort p;
  void _leave() { Navigator.of(c).pop(); }
  Widget build(c) => PayScreen(onCancel: _leave);
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a payment started in a helper and never cancelled',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._collector) { on<PayStarted>(_onStarted); }
  final Collector _collector;
  Future<void> _onStarted(E e, F f) async { await _collector.collect(r); }
}
''',
        'lib/features/a/application/collector.dart': r'''
class Collector {
  Collector(this._gateway);
  final PaymentGatewayPort _gateway;
  Future<void> stop() => _gateway.voidPayment(id);
  Future<void> collect(r) async { await _gateway.authorize(r); }
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 rejects a card sale started in a helper and never cancelled',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._runner) { on<PayStarted>((e, f) => _runner.run(r)); }
  final Runner _runner;
}
''',
        'lib/features/a/application/runner.dart': r'''
class Runner {
  Runner(this._edc);
  final EdcDriverPort _edc;
  Future<void> run(r) async { await _edc.startSale(r).last; }
}
''',
      },
      expectPass: false,
    );
    await runCase(
      name: 'FIN-13 allows a payment started and cancelled in a helper',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._collector) { on<PayStarted>(_onStarted); on<PayCancelled>((e, f) => _collector.stop()); }
  final Collector _collector;
  Future<void> _onStarted(E e, F f) async { await _collector.collect(r); }
  Future<void> close() { _collector.stop(); return super.close(); }
}
''',
        'lib/features/a/application/collector.dart': r'''
class Collector {
  Collector(this._gateway);
  final PaymentGatewayPort _gateway;
  Future<void> stop() => _gateway.voidPayment(id);
  Future<void> collect(r) async { await _gateway.authorize(r); }
}
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'FIN-13 allows a cancel through a shared helper',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class PayBloc extends Bloc<E, S> {
  PayBloc(this._pay) { on<PayCancelled>(_onCancelled); }
  final PaymentGatewayPort _pay;
  Future<void> run() async { await _pay.authorize(r); }
  Future<void> _onCancelled(E e, F f) async { await Canceller(_pay).cancel(); }
  Future<void> close() { Canceller(_pay).cancel(); return super.close(); }
}
''',
        'lib/domain/ledger/canceller.dart': r'''
class Canceller {
  Canceller(this._gateway);
  final PaymentGatewayPort _gateway;
  Future<void> cancel() => _gateway.voidPayment(id);
}
''',
        'lib/core/routing/hosts/pay_host.dart': r'''
class H { H(this.p); final PaymentGatewayPort p;
  Widget build(c) => PayScreen(onCancel: () => bloc.add(const PayCancelled()), onLeave: () => c.go(x));
}
''',
      },
      expectPass: true,
    );
    await runCase(
      name: 'FIN-13 allows a card sale cancelled on the terminal',
      verifier: 'verifications/tier1/financial/verify_abandoned_payment_cancel.dart',
      files: {
        'lib/features/a/presentation/bloc/pay_bloc.dart': r'''
class CardBloc extends Bloc<E, S> {
  CardBloc(this._edc) { on<CardCancelled>((e, f) => _edc.cancelActiveSale()); }
  final EdcDriverPort _edc;
  void run() { _edc.startSale(r); }
  Future<void> close() { _edc.cancelActiveSale(); return super.close(); }
}
''',
      },
      expectPass: true,
    );
    for (final (name, source, expectPass) in const [
      ('rejects a commission rate', 'const int commissionBasisPoints = 1000;', false),
      ('rejects a calculated commission', 'final c = sale.commission * 2;', false),
      ('rejects a commission total', 'final t = sum + sale.commissionMinor.minor;', false),
      ('rejects a written commission', 'const int commissionMinor = 500;', false),
      (
        'allows showing a commission',
        "final a = Money(_req<int>(json, 'commissionMinor'), currency);\n"
            'final b = Row(label: s.commission, amountMinor: sale.commissionMinor.minor);',
        true,
      ),
    ]) {
      await runCase(
        name: 'FIN-14 $name',
        verifier: 'verifications/tier1/financial/verify_backend_commission.dart',
        files: {'lib/features/a/application/a.dart': source},
        expectPass: expectPass,
      );
    }
    for (final (name, source, expectPass) in const [
      ('rejects a negated guest check', 'final ok = !context.accessMode.isSelfCheckout;', false),
      ('rejects a check that is not true', 'final ok = mode.isReseller == false;', false),
      ('rejects a not-equal mode', 'final ok = mode != AccessMode.selfCheckout;', false),
      (
        'rejects a catch-all mode case',
        'final ok = switch (mode) { AccessMode.reseller => false, _ => true };',
        false,
      ),
      (
        'allows naming who has access',
        'final ok = mode.isCashierAdmin;\n'
            'final label = mode.isSelfCheckout ? 1 : 2;\n'
            'final all = switch (mode) { AccessMode.reseller => false, '
            'AccessMode.cashierAdmin || AccessMode.selfCheckout => true };',
        true,
      ),
    ]) {
      await runCase(
        name: 'SEC-10 $name',
        verifier: 'verifications/tier1/security/verify_access_mode_allow_list.dart',
        files: {'lib/features/a/application/a.dart': source},
        expectPass: expectPass,
      );
    }
    await runCase(
      name: 'ARCH-22 allows valid anchor, superseded doc, and matching design tokens',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'verifications/checklists/a.yaml':
            'aspect: a\nspec_anchor: "docs/design/main.md"\npath_triggers:\n  - "lib/**"\ncriteria:\n  - id: ARCH-01\n    tier: 1\n    verifier: x.dart\n',
        'docs/design/main.md':
            '```yaml\ncolors:\n  primary: "#0071E3"\n  on-error: "#1D1D1F"\ntypography:\n  display-lg:\n    fontFamily: "Alata"\n```\n',
        'docs/design/old.md':
            '> **Status:** Superseded by [main.md](main.md).\n\nScreen 06 dark mode.\n',
        'lib/core/theme/pos_palette.dart':
            'final class PosPalette {\n  const PosPalette({\n    this.primary = const Color(0xFF0071E3),\n    this.onError = const Color(0xFFFFFFFF),\n  });\n}\n',
        'lib/core/theme/tokens.dart':
            "final class PosTypeScale {\n  const PosTypeScale({\n    this.displayFontFallback = const <String>['Alata'],\n  });\n}\n",
      },
      expectPass: true,
    );
    await runCase(
      name: 'ARCH-22 rejects missing checklist spec_anchor',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'verifications/checklists/a.yaml':
            'aspect: a\nspec_anchor: "docs/missing.md"\npath_triggers:\n  - "lib/**"\ncriteria:\n  - id: ARCH-01\n    tier: 1\n    verifier: x.dart\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-22 rejects overlapping active docs in docs/design',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'docs/design/main.md': '# Main\n',
        'docs/design/other.md': '# Other\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-22 rejects duplicate spec numeric prefix',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'docs/specs/00 - A.md': '# A\n',
        'docs/specs/00 - B.md': '# B\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-22 rejects canonical design color drift from PosPalette',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'docs/design/main.md': '```yaml\ncolors:\n  primary: "#123456"\n```\n',
        'lib/core/theme/pos_palette.dart':
            'final class PosPalette {\n  const PosPalette({\n    this.primary = const Color(0xFF0071E3),\n  });\n}\n',
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-22 rejects canonical design font drift from tokens.dart',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'docs/design/main.md':
            '```yaml\ntypography:\n  display-lg:\n    fontFamily: "Inter"\n```\n',
        'lib/core/theme/tokens.dart':
            "final class PosTypeScale {\n  const PosTypeScale({\n    this.displayFontFallback = const <String>['Alata'],\n  });\n}\n",
      },
      expectPass: false,
    );
    await runCase(
      name: 'ARCH-22 rejects Screen 06 dark mode in active design doc',
      verifier: 'verifications/tier1/arch/verify_doc_consistency.dart',
      files: {
        'docs/design/main.md': 'Generate Screen 06 with a dark-mode inspector.\n',
      },
      expectPass: false,
    );
    for (final (name, path, content, isCompressed, expectPass) in const [
      (
        'rejects compressed chaos code',
        'lib/arm64-v8a/libapp.so',
        'SimulatedHalEdcAdapter',
        true,
        false,
      ),
      (
        'rejects stored chaos code',
        'lib/arm64-v8a/libapp.so',
        'SimulatedHalEdcAdapter',
        false,
        false,
      ),
      ('rejects an APK without app code', 'assets/a.txt', 'hello', true, false),
      ('allows clean app code', 'lib/arm64-v8a/libapp.so', 'CashRailCapability', true, true),
    ]) {
      final apk = File('${tmp.path}/case_${passed + failed}.apk')
        ..writeAsBytesSync(_zipWithOneFile(path, content, isCompressed: isCompressed));
      final res = await Process.run(Platform.resolvedExecutable, [
        'run',
        '$repoRoot/verifications/tier2/verify_prod_chaos_stripped.dart',
        '--apk=${apk.path}',
      ], workingDirectory: repoRoot);
      if ((res.exitCode == 0) == expectPass) {
        passed++;
        stdout.writeln('  [OK] SEC-01 Tier 2 $name');
      } else {
        failed++;
        stderr.writeln('  [MISMATCH] SEC-01 Tier 2 $name (got exit=${res.exitCode})');
        stderr.writeln('    ${res.stdout}${res.stderr}');
      }
    }
  } finally {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  }

  stdout.writeln('\nSelf-test complete: $passed passed, $failed failed.');
  exit(failed == 0 ? 0 : 1);
}
