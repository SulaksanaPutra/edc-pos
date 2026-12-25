import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _resolveDartExecutable() {
  final envDart = Platform.environment['DART_EXECUTABLE'];
  if (envDart != null && envDart.isNotEmpty && File(envDart).existsSync()) {
    return envDart;
  }
  final resolved = Platform.resolvedExecutable;
  final sep = Platform.pathSeparator;
  final base = resolved.split(sep).last.toLowerCase();
  if (base == 'dart' || base == 'dart.exe') {
    return resolved;
  }
  final marker = '${sep}cache$sep';
  final idx = resolved.indexOf(marker);
  if (idx != -1) {
    final prefix = resolved.substring(0, idx + marker.length);
    final candidate = '${prefix}dart-sdk${sep}bin${sep}dart${Platform.isWindows ? '.exe' : ''}';
    if (File(candidate).existsSync()) {
      return candidate;
    }
  }
  return 'dart';
}

void main() {
  final dartBin = _resolveDartExecutable();

  group('ADR-0005 deterministic doc generators', () {
    test('ERD generator extracts 12 Drift tables with zero-byte repeat diff', () {
      final tmp = Directory.systemTemp.createTempSync('aegis_erd_test_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final snap = '${tmp.path}/drift_schema_v1.json';
      final erd = '${tmp.path}/erd.md';

      final run1 = Process.runSync(dartBin, <String>[
        'run',
        'tool/docs/generate_erd.dart',
        '--root=${Directory.current.path}',
        '--snapshot-out=$snap',
        '--erd-out=$erd',
      ]);
      expect(run1.exitCode, 0, reason: '${run1.stdout}\n${run1.stderr}');
      final erd1 = File(erd).readAsStringSync();
      final snap1 = File(snap).readAsStringSync();

      final run2 = Process.runSync(dartBin, <String>[
        'run',
        'tool/docs/generate_erd.dart',
        '--root=${Directory.current.path}',
        '--snapshot-out=$snap',
        '--erd-out=$erd',
      ]);
      expect(run2.exitCode, 0, reason: '${run2.stdout}\n${run2.stderr}');
      expect(File(erd).readAsStringSync(), erd1);
      expect(File(snap).readAsStringSync(), snap1);

      final decoded = jsonDecode(snap1) as Map<String, dynamic>;
      final tables = decoded['tables'] as List<dynamic>;
      expect(tables.length, 12);
      final names = tables.map((t) => (t as Map<String, dynamic>)['name'] as String).toList();
      expect(names, List<String>.of(names)..sort());
      expect(erd1, contains('erDiagram'));
      expect(erd1, contains(' PK'));
      expect(erd1, contains(' FK'));
      expect(erd1, contains(' UK'));
      expect(erd1, contains('payment_legs'));
    });

    test('Module map generator is deterministic and flags layer violations', () {
      final tmp = Directory.systemTemp.createTempSync('aegis_modmap_test_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: sample_app\n');
      _write(
        '${tmp.path}/lib/domain/a.dart',
        "import 'package:flutter/material.dart';\n"
            "import 'package:sample_app/adapters/b.dart';\n",
      );
      _write(
        '${tmp.path}/lib/adapters/b.dart',
        "import 'package:sample_app/features/pos/c.dart';\n",
      );
      _write(
        '${tmp.path}/lib/features/pos/c.dart',
        "import 'package:sample_app/adapters/b.dart';\n"
            "import 'package:sample_app/features/eod/d.dart';\n",
      );
      _write('${tmp.path}/lib/features/eod/d.dart', 'class D {}\n');

      final out = '${tmp.path}/docs/generated/module-map.md';
      final run1 = Process.runSync(dartBin, <String>[
        'run',
        'tool/docs/generate_module_map.dart',
        '--root=${tmp.path}',
        '--out=$out',
      ]);
      expect(run1.exitCode, 0, reason: '${run1.stdout}\n${run1.stderr}');
      final first = File(out).readAsStringSync();

      final run2 = Process.runSync(dartBin, <String>[
        'run',
        'tool/docs/generate_module_map.dart',
        '--root=${tmp.path}',
        '--out=$out',
      ]);
      expect(run2.exitCode, 0, reason: '${run2.stdout}\n${run2.stderr}');
      expect(File(out).readAsStringSync(), first);
      expect(first, contains('ARCH-01'));
      expect(first, contains('ARCH-02'));
      expect(first, contains('ARCH-04'));
      expect(first, contains('Circular import detected'));

      final strict = Process.runSync(dartBin, <String>[
        'run',
        'tool/docs/generate_module_map.dart',
        '--root=${tmp.path}',
        '--out=$out',
        '--strict',
      ]);
      expect(strict.exitCode, 1);
    });
  });
}

void _write(String path, String content) {
  final f = File(path);
  if (!f.parent.existsSync()) {
    f.parent.createSync(recursive: true);
  }
  f.writeAsStringSync(content);
}
