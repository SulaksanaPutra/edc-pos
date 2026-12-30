import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  final nullableDioFieldRx = RegExp(r'\bfinal\s+Dio\?\s+_(?:dio|sessionDio)\b');
  final nullableDioParamRx = RegExp(r'\bDio\?\s+dio\b');
  final fakeOfflineRx = RegExp(r'\b_createOfflineSession\b|rcpt-offline-');
  final streamMemberRx = RegExp(r'\bStream<[^>]+>');
  final disposeDeclRx = RegExp(r'\bFuture<void>\s+dispose\s*\(');
  final adapterCloseRx = RegExp(r'\bFuture<void>\s+close\s*\(');
  final fieldStreamControllerDeclRx = RegExp(
    r'\bfinal\s+StreamController<[^>]+>\s+_\w+\s*=\s*StreamController<[^>]+>\s*\(',
  );
  final broadcastDeclRx = RegExp(
    r'^final\s+StreamController<[^>]+>\s+_\w+\s*=\s*StreamController<[^>]+>\.broadcast\(',
  );

  for (final file in listDartFiles(root, 'lib/adapters/gateway')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.endsWith('_bff_adapter.dart') && !rel.endsWith('bff_sync_adapter.dart')) {
      continue;
    }
    final source = file.readAsStringSync();
    for (final m in nullableDioFieldRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-08',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'BFF adapters must hold non-null Dio fields (no Dio? _dio / Dio? _sessionDio).',
        ),
      );
    }
    for (final m in nullableDioParamRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-08',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'BFF adapters must require non-null Dio (use required Dio dio).',
        ),
      );
    }
    for (final m in fakeOfflineRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-08',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'BFF adapters must not synthesize fake offline sessions or receipts.',
        ),
      );
    }
  }

  for (final file in listDartFiles(root, 'lib/ports')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    if (!source.contains('abstract interface class ')) {
      continue;
    }
    if (streamMemberRx.hasMatch(source) && !disposeDeclRx.hasMatch(source)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-08',
          file: rel,
          line: 1,
          message: 'Stream-exposing port interfaces must declare Future<void> dispose();.',
        ),
      );
    }
  }

  for (final file in listDartFiles(root, 'lib/adapters')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in adapterCloseRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-08',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'Adapters must name lifecycle cleanup dispose(), not close().',
        ),
      );
    }
    for (final m in fieldStreamControllerDeclRx.allMatches(source)) {
      final snippet = source.substring(m.start);
      if (!broadcastDeclRx.hasMatch(snippet)) {
        violations.add(
          GateViolation(
            ruleId: 'DB-08',
            file: rel,
            line: lineNumberAtOffset(source, m.start),
            message:
                'Instance-field StreamController declarations in adapters must use .broadcast().',
          ),
        );
      }
    }
  }

  finishGate('DB-08', violations);
}
