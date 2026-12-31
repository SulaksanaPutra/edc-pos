import 'dart:io';

import '../lib/gate_utils.dart';

String? _englishString(String root, String area, String getter) {
  final fileName = area.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m.group(0)!.toLowerCase()}');
  final file = File('$root/lib/core/copy/strings/${fileName}_strings_en.dart');
  if (!file.existsSync()) {
    return null;
  }
  return RegExp(
    "String get $getter =>\\s*'([^']+)';",
  ).firstMatch(file.readAsStringSync())?.group(1);
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  const scriptRel = 'tools/screenshots.sh';
  const manifestRel = 'tools/screenshot_manifest.txt';
  const testRel = 'test/qa_screenshot_capture_test.dart';

  final scriptFile = File('$root/$scriptRel');
  final manifestFile = File('$root/$manifestRel');
  final testFile = File('$root/$testRel');

  if (!scriptFile.existsSync()) {
    violations.add(
      GateViolation(
        ruleId: 'UI-16',
        file: scriptRel,
        line: 1,
        message: 'Missing screenshot runner script $scriptRel.',
      ),
    );
  }
  if (!manifestFile.existsSync()) {
    violations.add(
      GateViolation(
        ruleId: 'UI-16',
        file: manifestRel,
        line: 1,
        message: 'Missing screenshot manifest $manifestRel.',
      ),
    );
  }
  if (!testFile.existsSync()) {
    violations.add(
      GateViolation(
        ruleId: 'UI-16',
        file: testRel,
        line: 1,
        message: 'Missing screenshot capture test $testRel.',
      ),
    );
  }

  if (violations.isNotEmpty) {
    finishGate('UI-16', violations);
  }

  final scriptSource = scriptFile.readAsStringSync();
  if (!scriptSource.contains('test/qa_screenshot_capture_test.dart')) {
    violations.add(
      GateViolation(
        ruleId: 'UI-16',
        file: scriptRel,
        line: 1,
        message: '$scriptRel must run test/qa_screenshot_capture_test.dart.',
      ),
    );
  }
  if (!scriptSource.contains('tools/screenshot_manifest.txt') || !scriptSource.contains('! -s ')) {
    violations.add(
      GateViolation(
        ruleId: 'UI-16',
        file: scriptRel,
        line: 1,
        message:
            '$scriptRel must verify every entry in tools/screenshot_manifest.txt exists and is '
            'non-empty (using -s check).',
      ),
    );
  }

  final manifestRawLines = manifestFile.readAsStringSync().split('\n');
  final manifestEntries = <String>{};
  final pngPathRx = RegExp(r'^screenshots/(?:[a-z0-9_]+/){3}[a-zA-Z0-9_\-]+\.png$');

  for (var i = 0; i < manifestRawLines.length; i++) {
    final trimmed = manifestRawLines[i].trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    if (!pngPathRx.hasMatch(trimmed)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-16',
          file: manifestRel,
          line: i + 1,
          message:
              'Invalid manifest entry "$trimmed". Expected '
              'screenshots/<tenant>/<area>/<screen>/<name>.png.',
        ),
      );
      continue;
    }
    if (!manifestEntries.add(trimmed)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-16',
          file: manifestRel,
          line: i + 1,
          message: 'Duplicate manifest entry "$trimmed".',
        ),
      );
    }
  }

  final testSource = testFile.readAsStringSync();
  final captureRx = RegExp(r"screenshots/(?:[a-zA-Z0-9_\-]+/)+[a-zA-Z0-9_\-]+\.png");
  final testCaptureEntries = <String>{};
  for (final m in captureRx.allMatches(testSource)) {
    testCaptureEntries.add(m.group(0)!);
  }

  for (final entry in manifestEntries) {
    if (!testCaptureEntries.contains(entry)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-16',
          file: manifestRel,
          line: 1,
          message:
              'Manifest entry "$entry" is not captured in $testRel. Add a capture or remove the '
              'stale entry.',
        ),
      );
    }
  }

  for (final entry in testCaptureEntries) {
    if (!manifestEntries.contains(entry)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-16',
          file: testRel,
          line: 1,
          message:
              'Capture "$entry" in $testRel is missing from $manifestRel. Register it so '
              '$scriptRel verifies it.',
        ),
      );
    }
  }

  final surfaceFileRx = RegExp(
    r'_(screen|modal|drawer|popover|dialog|view|cockpit|desk|shell)\.dart$',
  );
  final candidateFiles = <File>[
    ...listDartFiles(root, 'lib/features'),
    ...listDartFiles(root, 'lib/core/ui/shells'),
  ];

  for (final file in candidateFiles) {
    final rel = toRelativePath(root, file.path);
    if (!rel.contains('/presentation/') && !rel.startsWith('lib/core/ui/shells/')) {
      continue;
    }
    if (!surfaceFileRx.hasMatch(rel)) {
      continue;
    }
    final importPath = rel.startsWith('lib/') ? rel.substring(4) : rel;
    if (!testSource.contains(importPath)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-16',
          file: rel,
          line: 1,
          message:
              'UI surface "$rel" is not imported in $testRel. Add screenshot coverage and update '
              '$manifestRel.',
        ),
      );
    }
  }

  final titleStringRx = RegExp(r'title\s*:\s*(?:context\.)?strings\.(\w+)\.(\w+)');
  final titleRx = RegExp(r"""title\s*:\s*['"]([^'"]+)['"]""");
  for (final hostsFile in listDartFiles(root, 'lib/core/routing')) {
    final hostsRel = toRelativePath(root, hostsFile.path);
    final hostsSource = hostsFile.readAsStringSync();
    for (final span in findBalancedConstructorSpans(hostsSource, 'SupervisorElevationModal')) {
      final titleMatch = titleRx.firstMatch(span.body) ?? titleStringRx.firstMatch(span.body);
      if (titleMatch == null) {
        continue;
      }
      final title = titleMatch.groupCount == 1
          ? titleMatch.group(1)!
          : _englishString(root, titleMatch.group(1)!, titleMatch.group(2)!);
      if (title == null) {
        violations.add(
          GateViolation(
            ruleId: 'UI-16',
            file: hostsRel,
            line: lineNumberAtOffset(hostsSource, span.offset + titleMatch.start),
            message:
                'SupervisorElevationModal title "${titleMatch.group(2)}" has no plain English text in '
                'lib/core/copy/strings/, so its screenshot coverage cannot be checked.',
          ),
        );
        continue;
      }
      if (!testSource.contains("'$title'") && !testSource.contains('"$title"')) {
        violations.add(
          GateViolation(
            ruleId: 'UI-16',
            file: hostsRel,
            line: lineNumberAtOffset(hostsSource, span.offset + titleMatch.start),
            message:
                'SupervisorElevationModal(title: "$title") in $hostsRel is not covered in '
                '$testRel.',
          ),
        );
      }
    }
  }

  finishGate('UI-16', violations);
}
