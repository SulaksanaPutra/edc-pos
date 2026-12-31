import 'dart:io';

import '../lib/gate_utils.dart';

const Map<String, int> _knownGaps = <String, int>{
  'lib/features/payment_execution/presentation/bloc/edc_payment_execution_bloc.dart': 1,
  'lib/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart': 1,
};

final RegExp _walWriteRx = RegExp(
  r'\b_?(?:\w+\.)?\w*[wW]alRepository(?:Port>\(\))?\s*\.\s*'
  r'(?:insert|persist|record|write|save|update|commit|append|enqueue|mark)'
  r'(?!\w*(?:Shift|Eod|Exception))\w*\s*\(',
);

const String _externalMethod =
    r'(?!(?:query|fetch|check|get|cancel|dispose|commit|release)\w*)([a-z]\w*)\s*\(';

final RegExp _portNameRx = RegExp(r'\b(?:EdcDriverPort|PaymentGatewayPort)\??\s+(\w+)\s*[;,=)}]');
final RegExp _classRx = RegExp(r'\bclass\s+(\w+)');

class _Unit {
  _Unit(this.file, this.code, this.functions);

  final String file;
  final String code;
  final List<DartFunction> functions;
}

bool _isSavedBefore(String body, int offset) =>
    _walWriteRx.allMatches(body).any((m) => m.start < offset);

String _enclosingClass(String code, int offset) {
  var name = '';
  for (final m in _classRx.allMatches(code)) {
    if (m.start > offset) break;
    name = m.group(1)!;
  }
  return name;
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final units = <_Unit>[
    for (final file in listDartFiles(root, 'lib'))
      if (!_isOutOfScope(toRelativePath(root, file.path)))
        () {
          final code = stripCommentsAndStrings(file.readAsStringSync());
          return _Unit(toRelativePath(root, file.path), code, findFunctions(code));
        }(),
  ];
  final violations = <GateViolation>[];

  void report(_Unit unit, int offset) => violations.add(
    GateViolation(
      ruleId: 'DB-02',
      file: unit.file,
      line: lineNumberAtOffset(unit.code, offset),
      message:
          'A card terminal or gateway request starts before the payment is saved locally. Save the '
          'order and payment leg first.',
    ),
  );

  final visited = <String>{};
  void checkCallers(_Unit unit, DartFunction function, int ioOffset) {
    if (!visited.add('${unit.file}:${function.offset}')) return;
    final owner = _enclosingClass(unit.code, function.offset);
    final callRx = RegExp('(?<!\\w)${RegExp.escape(function.name)}\\s*\\(');
    var hasCaller = false;
    for (final other in units) {
      final isSameFile = other.file == unit.file;
      if (!isSameFile && (owner.isEmpty || !RegExp('\\b$owner\\b').hasMatch(other.code))) continue;
      for (final caller in other.functions) {
        if (isSameFile && caller.offset == function.offset) continue;
        for (final call in callRx.allMatches(caller.body)) {
          final innermost = other.functions.where(
            (f) =>
                f.offset != caller.offset &&
                f.bodyOffset > caller.bodyOffset &&
                f.bodyOffset <= caller.bodyOffset + call.start &&
                f.bodyEnd > caller.bodyOffset + call.start,
          );
          if (innermost.isNotEmpty) continue;
          if (other.functions.any((f) => f.offset == caller.bodyOffset + call.start)) continue;
          hasCaller = true;
          if (!_isSavedBefore(caller.body, call.start)) {
            checkCallers(other, caller, caller.bodyOffset + call.start);
          }
        }
      }
    }
    if (!hasCaller) report(unit, ioOffset);
  }

  for (final unit in units) {
    final receivers = <String>{
      for (final m in _portNameRx.allMatches(unit.code)) RegExp.escape(m.group(1)!),
    };
    final ioRx = RegExp(
      '(?<!\\w)(?:_?(?:edcDriver|paymentGateway)|\\w+<(?:EdcDriverPort|PaymentGatewayPort)>\\(\\)'
      '${receivers.map((name) => '|$name').join()})[!?]?\\s*\\.\\s*$_externalMethod',
    );
    for (final io in ioRx.allMatches(unit.code)) {
      final enclosing =
          unit.functions.where((f) => f.bodyOffset <= io.start && f.bodyEnd > io.start).toList()
            ..sort((a, b) => a.bodyOffset.compareTo(b.bodyOffset));
      if (enclosing.isEmpty) {
        report(unit, io.start);
        continue;
      }
      final function = enclosing.first;
      if (!_isSavedBefore(function.body, io.start - function.bodyOffset)) {
        checkCallers(unit, function, io.start);
      }
    }
  }

  for (final MapEntry(key: file, value: allowed) in _knownGaps.entries) {
    if (!File('$root/$file').existsSync()) continue;
    final found = violations.where((v) => v.file == file).toList();
    if (found.length < allowed) {
      violations.add(
        GateViolation(
          ruleId: 'DB-02',
          file: file,
          line: 1,
          message: 'This file now saves first. Remove it from _knownGaps in the DB-02 verifier.',
        ),
      );
    } else if (found.length == allowed) {
      violations.removeWhere(found.contains);
      for (final gap in found) {
        stdout.writeln('KNOWN GAP $gap');
      }
    }
  }

  finishGate('DB-02', violations);
}

bool _isOutOfScope(String rel) {
  final shared = sharedLayerPath(rel);
  return shared.startsWith('lib/adapters/') ||
      shared.startsWith('lib/ports/') ||
      rel.startsWith('lib/features/chaos_console/');
}
