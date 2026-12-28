import 'dart:io';

import '../lib/gate_utils.dart';

/// UI-16: Deterministic screenshot coverage & manifest drift gate.
/// Ensures `tool/screenshots.sh`, `tool/screenshot_manifest.txt`, and
/// `test/qa_screenshot_capture_test.dart` never miss a screen, modal, drawer,
/// popover, dialog, view, shell, or SupervisorElevationModal call site.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  const scriptRel = 'tool/screenshots.sh';
  const manifestRel = 'tool/screenshot_manifest.txt';
  const testRel = 'test/qa_screenshot_capture_test.dart';
  const hostsRel = 'lib/core/routing/app_route_hosts.dart';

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
  if (!scriptSource.contains('tool/screenshot_manifest.txt') ||
      !scriptSource.contains('! -s ')) {
    violations.add(
      GateViolation(
        ruleId: 'UI-16',
        file: scriptRel,
        line: 1,
        message:
            '$scriptRel must verify every entry in tool/screenshot_manifest.txt exists and is '
            'non-empty (using -s check).',
      ),
    );
  }

  final manifestRawLines = manifestFile.readAsStringSync().split('\n');
  final manifestEntries = <String>{};
  final pngPathRx = RegExp(r'^screenshots/[a-zA-Z0-9_\-]+/[a-zA-Z0-9_\-]+\.png$');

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
              'Invalid manifest entry "$trimmed". Expected screenshots/<group>/<name>.png.',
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
  final captureRx = RegExp(r"screenshots/[a-zA-Z0-9_\-]+/[a-zA-Z0-9_\-]+\.png");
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

  final hostsFile = File('$root/$hostsRel');
  if (hostsFile.existsSync()) {
    final hostsSource = hostsFile.readAsStringSync();
    final titleRx = RegExp(r"""title\s*:\s*['"]([^'"]+)['"]""");
    for (final span in findBalancedConstructorSpans(hostsSource, 'SupervisorElevationModal')) {
      final titleMatch = titleRx.firstMatch(span.body);
      if (titleMatch == null) {
        continue;
      }
      final title = titleMatch.group(1)!;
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
