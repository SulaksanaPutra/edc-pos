import 'dart:convert';
import 'dart:io';

const int _failureModeCount = 19;
final RegExp _failureModeId = RegExp(r'\bFM-\d{2}\b');

List<String> findProblems(Iterable<String> reportLines) {
  final names = <int, String>{};
  final covered = <String>{};
  final problems = <String>[];
  var isComplete = false;
  for (final line in reportLines) {
    if (!line.startsWith('{')) {
      continue;
    }
    final event = jsonDecode(line) as Map<String, Object?>;
    switch (event['type']) {
      case 'testStart':
        final test = event['test']! as Map<String, Object?>;
        names[test['id']! as int] = test['name']! as String;
      case 'testDone':
        final name = names[event['testID']] ?? '';
        final isPassed = event['result'] == 'success' && event['skipped'] != true;
        if (!isPassed) {
          problems.add('did not pass: $name');
        } else if (event['hidden'] != true) {
          covered.addAll(_failureModeId.allMatches(name).map((match) => match.group(0)!));
        }
      case 'done':
        isComplete = event['success'] == true;
    }
  }
  if (!isComplete) {
    problems.add('the test run did not finish successfully');
  }
  for (var number = 1; number <= _failureModeCount; number++) {
    final id = 'FM-${number.toString().padLeft(2, '0')}';
    if (!covered.contains(id)) {
      problems.add('$id has no passing test');
    }
  }
  return problems;
}

Future<void> main() async {
  final run = await Process.run('flutter', <String>[
    'test',
    'test/integration',
    '--reporter',
    'json',
  ], runInShell: true);
  final problems = findProblems(LineSplitter.split(run.stdout as String));
  if (run.exitCode == 0 && problems.isEmpty) {
    stdout.writeln('PASS [Tier 3]: all $_failureModeCount failure modes have passing tests.');
    return;
  }
  stderr
    ..writeln('FAIL [Tier 3]: flutter test exit code ${run.exitCode}')
    ..writeln(problems.map((problem) => '  - $problem').join('\n'))
    ..writeln(run.stderr);
  exitCode = 1;
}
