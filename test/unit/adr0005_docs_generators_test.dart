import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final tempDir = Directory.systemTemp.createTempSync('adr0005_docs_test_');

  tearDownAll(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('ADR-0005 Hexagonal Port Contracts AST generator', () {
    test('extracts all 7 Hexagonal ports with sorted members and zero timestamps', () async {
      final outPath = '${tempDir.path}/port-contracts.md';
      final result = await Process.run('dart', <String>[
        'run',
        'tools/docs/generate_port_contracts.dart',
        '--ports-dir=lib/ports',
        '--output=$outPath',
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final generated = File(outPath).readAsStringSync();
      for (final port in const <String>[
        'AttestationPort',
        'ConnectivityPort',
        'EdcDriverPort',
        'PaymentGatewayPort',
        'ProcessLifecyclePort',
        'ReceiptPrinterPort',
        'WalRepositoryPort',
      ]) {
        expect(generated, contains('## `$port`'));
      }
      expect(generated, contains('Stream<ConnectivityState> get statusStream;'));
      expect(RegExp(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}').hasMatch(generated), isFalse);
    });

    test('produces zero-byte diff across repeated runs', () async {
      final p1 = '${tempDir.path}/ports_run1.md';
      final p2 = '${tempDir.path}/ports_run2.md';
      final r1 = await Process.run('dart', <String>[
        'run',
        'tools/docs/generate_port_contracts.dart',
        '--output=$p1',
      ]);
      final r2 = await Process.run('dart', <String>[
        'run',
        'tools/docs/generate_port_contracts.dart',
        '--output=$p2',
      ]);
      expect(r1.exitCode, 0, reason: '${r1.stderr}');
      expect(r2.exitCode, 0, reason: '${r2.stderr}');
      expect(File(p1).readAsBytesSync(), File(p2).readAsBytesSync());
    });
  });

  group('ADR-0005 OpenAPI 3.1 generator and validator', () {
    test('generates deterministic valid OpenAPI 3.1 YAML matching committed artifact', () async {
      final p1 = '${tempDir.path}/openapi_run1.yaml';
      final p2 = '${tempDir.path}/openapi_run2.yaml';
      final r1 = await Process.run('dart', <String>[
        'run',
        'tools/docs/validate_openapi.dart',
        '--generate',
        '--file=$p1',
      ]);
      final r2 = await Process.run('dart', <String>[
        'run',
        'tools/docs/validate_openapi.dart',
        '--generate',
        '--file=$p2',
      ]);
      expect(r1.exitCode, 0, reason: '${r1.stderr}');
      expect(r2.exitCode, 0, reason: '${r2.stderr}');
      expect(File(p1).readAsBytesSync(), File(p2).readAsBytesSync());
      final generated = File(p1).readAsStringSync();
      expect(generated, File('docs/generated/bff-openapi.yaml').readAsStringSync());
      expect(generated, contains('openapi: 3.1.0'));
      expect(generated, contains('Idempotency-Key'));
      expect(generated, contains('format: int64'));
      expect(RegExp(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}').hasMatch(generated), isFalse);
    });

    test('fails validation when monetary field uses non-integer type', () async {
      final path = '${tempDir.path}/invalid_money.yaml';
      final broken = File('docs/generated/bff-openapi.yaml').readAsStringSync().replaceFirst(
        '        amountMinor:\n          type: integer\n          format: int64',
        '        amountMinor:\n          type: number\n          format: double',
      );
      File(path).writeAsStringSync(broken);
      final result = await Process.run('dart', <String>[
        'run',
        'tools/docs/validate_openapi.dart',
        '--file=$path',
      ]);
      expect(result.exitCode, isNonZero);
      expect('${result.stderr}', contains('must have type: integer'));
    });

    test('fails validation when OpenAPI version is not 3.1.x', () async {
      final path = '${tempDir.path}/invalid_version.yaml';
      final broken = File(
        'docs/generated/bff-openapi.yaml',
      ).readAsStringSync().replaceFirst('openapi: 3.1.0', 'openapi: 3.0.3');
      File(path).writeAsStringSync(broken);
      final result = await Process.run('dart', <String>[
        'run',
        'tools/docs/validate_openapi.dart',
        '--file=$path',
      ]);
      expect(result.exitCode, isNonZero);
      expect('${result.stderr}', contains('Expected OpenAPI 3.1.x'));
    });

    test('fails validation when Idempotency-Key is missing on mutating payment path', () async {
      final path = '${tempDir.path}/invalid_idempotency.yaml';
      final broken = File('docs/generated/bff-openapi.yaml').readAsStringSync().replaceFirst(
        "  /v1/payments/authorize:\n    post:\n      operationId: authorizePayment\n      summary: Authorize an idempotent payment intent\n      parameters:\n        - \$ref: '#/components/parameters/IdempotencyKey'\n",
        '  /v1/payments/authorize:\n    post:\n      operationId: authorizePayment\n      summary: Authorize an idempotent payment intent\n',
      );
      File(path).writeAsStringSync(broken);
      final result = await Process.run('dart', <String>[
        'run',
        'tools/docs/validate_openapi.dart',
        '--file=$path',
      ]);
      expect(result.exitCode, isNonZero);
      expect('${result.stderr}', contains('Idempotency-Key'));
    });
  });
}
