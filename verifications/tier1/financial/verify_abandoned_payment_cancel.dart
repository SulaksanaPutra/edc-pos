import '../lib/gate_utils.dart';

final RegExp _classRx = RegExp(r'\bclass\s+(\w+)');
final RegExp _portNameRx = RegExp(r'\b(PaymentGatewayPort|EdcDriverPort)\??\s+(\w+)\s*[;,=)}]');
final RegExp _portRx = RegExp(r'\b(?:PaymentGatewayPort|EdcDriverPort)\b');
final RegExp _cancelHandlerRx = RegExp(r'\bon<\w*Cancel\w*>\s*\(\s*');
final RegExp _cancelCallbackRx = RegExp(r'\bonCancel\w*\s*:\s*');
final RegExp _navigationRx = RegExp(r'\.\s*(?:go|goNamed|pop|maybePop|push\w*)\s*\(');
final RegExp _wordRx = RegExp(r'\w+');
final RegExp _calledRx = RegExp(r'(\.\s*)?\b(\w+)\s*\(');
final RegExp _thisCallRx = RegExp(r'(?<![\w.])this\.(\w+)\s*\(');
final RegExp _requestRx = RegExp(r'\.\s*add\s*\(');

const Map<String, ({String start, String cancel})> _portCalls =
    <String, ({String start, String cancel})>{
      'PaymentGatewayPort': (start: r'(?:authorize|hold)', cancel: r'(?:voidPayment|releaseHold)'),
      'EdcDriverPort': (start: r'(?:start|request)\w*', cancel: r'cancel\w*'),
    };

class _Class {
  _Class(this.file, this.fileCode, this.fileWords, this.name, this.start, this.end);

  final String file;
  final String fileCode;
  final Set<String> fileWords;
  final String name;
  final int start;
  final int end;

  late final String code = fileCode.substring(start, end);
  late final List<DartFunction> functions = findFunctions(code);

  final Map<String, List<RegExpMatch>> _calls = <String, List<RegExpMatch>>{};

  List<RegExpMatch> callsOn(String port, String method) => _calls.putIfAbsent('$port $method', () {
    final names = <String>{
      for (final m in _portNameRx.allMatches(code))
        if (m.group(1) == port) RegExp.escape(m.group(2)!),
    };
    final receivers = <String>[...names, '\\w+<$port>\\(\\)'].join('|');
    return RegExp(
      '(?<!\\w)(?:$receivers)[!?]?\\s*\\.\\s*(?:$method)\\s*\\(',
    ).allMatches(code).toList(growable: false);
  });
}

({Set<String> own, Set<String> other}) _callsIn(String body) {
  final own = <String>{for (final m in _thisCallRx.allMatches(body)) m.group(1)!};
  final other = <String>{};
  for (final m in _calledRx.allMatches(body)) {
    (m.group(1) == null ? own : other).add(m.group(2)!);
  }
  return (own: own, other: other);
}

String _argumentAt(String code, int start) {
  var depth = 0;
  for (var i = start; i < code.length; i++) {
    final char = code[i];
    if ('([{'.contains(char)) depth++;
    if (')]}'.contains(char) && depth-- == 0) return code.substring(start, i);
    if (char == ',' && depth == 0) return code.substring(start, i);
  }
  return code.substring(start);
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final classes = <_Class>[];

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final shared = sharedLayerPath(rel);
    if (shared.startsWith('lib/adapters/') || shared.startsWith('lib/ports/')) continue;
    final code = stripCommentsAndStrings(file.readAsStringSync());
    final words = <String>{for (final m in _wordRx.allMatches(code)) m.group(0)!};
    for (final m in _classRx.allMatches(code)) {
      final open = code.indexOf('{', m.end);
      if (open < 0) continue;
      final close = matchingCloseIndex(code, open);
      final end = close < code.length ? close + 1 : code.length;
      classes.add(_Class(rel, code, words, m.group(1)!, m.start, end));
    }
    if (!_portRx.hasMatch(code)) continue;
    final functions = findFunctions(code);
    for (final m in _cancelCallbackRx.allMatches(code)) {
      final value = _argumentAt(code, m.end).trim();
      final body = functions
          .where((function) => function.name == value)
          .map((function) => function.body)
          .followedBy(<String>[value])
          .first;
      if (_navigationRx.hasMatch(body) && !_requestRx.hasMatch(body)) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-13',
            file: rel,
            line: lineNumberAtOffset(code, m.start),
            message:
                'This cancel button only changes the screen. The customer can still pay. Cancel '
                'the payment at the terminal or bank first.',
          ),
        );
      }
    }
  }

  final classesByName = <String, List<_Class>>{};
  for (final target in classes) {
    classesByName.putIfAbsent(target.name, () => <_Class>[]).add(target);
  }

  bool reachesCall(
    _Class owner,
    String body,
    String port,
    String method, [
    Set<DartFunction>? seen,
  ]) {
    if (owner.callsOn(port, method).any((call) => body.contains(call.group(0)!))) return true;
    final visited = seen ?? <DartFunction>{};
    final called = _callsIn(body);
    final targets = <_Class>{owner, for (final word in owner.fileWords) ...?classesByName[word]};
    for (final target in targets) {
      final names = identical(target, owner) ? called.own : called.other;
      for (final function in target.functions) {
        if (!names.contains(function.name) || !visited.add(function)) continue;
        if (reachesCall(target, function.body, port, method, visited)) return true;
      }
    }
    return false;
  }

  for (final bloc in classes) {
    final header = bloc.code.substring(0, bloc.code.indexOf('{'));
    if (!RegExp(r'\b(?:Bloc|Cubit)<').hasMatch(header)) continue;
    for (final MapEntry(key: port, value: calls) in _portCalls.entries) {
      final starts = bloc.callsOn(port, calls.start);
      final startsInHelper = bloc.functions.any(
        (function) => reachesCall(bloc, function.body, port, calls.start),
      );
      if (starts.isEmpty && !startsInHelper) continue;
      final cancelBodies = <String>[
        for (final m in _cancelHandlerRx.allMatches(bloc.code))
          () {
            final handler = _argumentAt(bloc.code, m.end).trim();
            return bloc.functions
                .where((function) => function.name == handler)
                .map((function) => function.body)
                .followedBy(<String>[handler])
                .first;
          }(),
        if (header.contains('Cubit<'))
          for (final function in bloc.functions)
            if (function.name.startsWith('cancel')) function.body,
      ];
      final closeBodies = <String>[
        for (final function in bloc.functions)
          if (function.name == 'close') function.body,
      ];
      for (final (moment, bodies) in <(String, List<String>)>[
        ('the cashier cancels', cancelBodies),
        ('the screen closes', closeBodies),
      ]) {
        if (bodies.any((body) => reachesCall(bloc, body, port, calls.cancel))) continue;
        violations.add(
          GateViolation(
            ruleId: 'FIN-13',
            file: bloc.file,
            line: lineNumberAtOffset(bloc.fileCode, bloc.start + (starts.firstOrNull?.start ?? 0)),
            message:
                '${bloc.name} starts a payment but does not cancel it when $moment. The customer '
                'can still pay. Send a cancel request to $port.',
          ),
        );
      }
    }
  }

  finishGate('FIN-13', violations);
}
