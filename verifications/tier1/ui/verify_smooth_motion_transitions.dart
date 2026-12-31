import '../lib/gate_utils.dart';

List<({String body, int offset})> _findCallSpans(String code, String name) {
  final results = <({String body, int offset})>[];
  final startRx = RegExp('(?<![A-Za-z0-9_.])\\b$name\\s*(?:<[^>]+>)?\\s*\\(');
  for (final m in startRx.allMatches(code)) {
    var depth = 1;
    var i = m.end;
    while (i < code.length && depth > 0) {
      final ch = code[i];
      if (ch == '(') depth++;
      if (ch == ')') depth--;
      i++;
    }
    results.add((body: code.substring(m.end, i > m.end ? i - 1 : i), offset: m.start));
  }
  return results;
}

String? _extractTopLevelNamedArg(String body, String argName) {
  var parenDepth = 0;
  var bracketDepth = 0;
  var braceDepth = 0;
  final rx = RegExp('\\b$argName\\s*:');
  for (final m in rx.allMatches(body)) {
    parenDepth = 0;
    bracketDepth = 0;
    braceDepth = 0;
    for (var i = 0; i < m.start; i++) {
      final ch = body[i];
      if (ch == '(') parenDepth++;
      if (ch == ')') parenDepth--;
      if (ch == '[') bracketDepth++;
      if (ch == ']') bracketDepth--;
      if (ch == '{') braceDepth++;
      if (ch == '}') braceDepth--;
    }
    if (parenDepth != 0 || bracketDepth != 0 || braceDepth != 0) {
      continue;
    }
    var p = 0;
    var b = 0;
    var c = 0;
    var i = m.end;
    while (i < body.length) {
      final ch = body[i];
      if (ch == '(') p++;
      if (ch == ')') p--;
      if (ch == '[') b++;
      if (ch == ']') b--;
      if (ch == '{') c++;
      if (ch == '}') c--;
      if (ch == ',' && p == 0 && b == 0 && c == 0) {
        break;
      }
      i++;
    }
    return body.substring(m.end, i).trim();
  }
  return null;
}

bool _hasTopLevelConditional(String expr) {
  final trimmed = expr.trim();
  if (trimmed.startsWith('switch')) {
    return true;
  }
  var p = 0;
  var b = 0;
  var c = 0;
  for (var i = 0; i < trimmed.length; i++) {
    final ch = trimmed[i];
    if (ch == '(') p++;
    if (ch == ')') p--;
    if (ch == '[') b++;
    if (ch == ']') b--;
    if (ch == '{') c++;
    if (ch == '}') c--;
    if (p == 0 && b == 0 && c == 0 && ch == '?') {
      final next = i + 1 < trimmed.length ? trimmed[i + 1] : '';
      final prev = i > 0 ? trimmed[i - 1] : '';
      if (next != '?' && prev != '?' && next != '.' && next != '[') {
        return true;
      }
    }
  }
  return false;
}

String? _extractLocalInitializer(String clean, String ident) {
  final rx = RegExp('\\bfinal\\s+(?:[A-Za-z0-9_<>?]+\\s+)?$ident\\s*=');
  final m = rx.firstMatch(clean);
  if (m == null) {
    return null;
  }
  var p = 0;
  var b = 0;
  var c = 0;
  var i = m.end;
  while (i < clean.length) {
    final ch = clean[i];
    if (ch == '(') p++;
    if (ch == ')') p--;
    if (ch == '[') b++;
    if (ch == ']') b--;
    if (ch == '{') c++;
    if (ch == '}') c--;
    if (ch == ';' && p == 0 && b == 0 && c == 0) {
      break;
    }
    i++;
  }
  return clean.substring(m.end, i).trim();
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final rawShowDialogRx = RegExp(r'\bshowDialog\s*(?:<[^>]+>)?\s*\(');
  final unconditionalZeroDurationRx = RegExp(r'\bduration\s*:\s*Duration\.zero\s*(?:,|\))');
  final curveParamRx = RegExp(r'\bcurve\s*:');
  final switchInCurveRx = RegExp(r'\bswitchInCurve\s*:');
  final switchOutCurveRx = RegExp(r'\bswitchOutCurve\s*:');
  final firstCurveRx = RegExp(r'\bfirstCurve\s*:');
  final secondCurveRx = RegExp(r'\bsecondCurve\s*:');
  final transitionDurationRx = RegExp(r'\btransitionDuration\s*:');
  final reverseTransitionDurationRx = RegExp(r'\breverseTransitionDuration\s*:');
  final transitionBuilderRx = RegExp(r'\btransitionBuilder\s*:');
  final transitionsBuilderRx = RegExp(r'\btransitionsBuilder\s*:');
  final sheetAnimationStyleRx = RegExp(r'\bsheetAnimationStyle\s*:');
  final curvedAnimRx = RegExp(r'\b(?:CurvedAnimation|CurveTween)\s*\(');
  final viewInsetsRx = RegExp(r'\bMediaQuery\.viewInsets(?:Of)?\b');
  final bottomInsetPaddingRx = RegExp(
    r'padding\s*:\s*(?:const\s+)?EdgeInsets\.only\s*\([^)]*\bbottom\s*:',
  );
  final interactiveSurfaceFileRx = RegExp(
    r'_(?:modal|drawer|popover|dialog|sheet|execution_screen)\.dart$',
  );
  final collectionElseRx = RegExp(r'^\s*(?:\]\s*)?else(?:\s+if\b|\s*$)');
  final staticLayoutIfRx = RegExp(r'\bif\s*\(\s*(?:isTablet|isEmbeddedInDrawer)\b');

  const curveRequiredWidgets = <String>[
    'AnimatedContainer',
    'AnimatedAlign',
    'AnimatedScale',
    'AnimatedOpacity',
    'AnimatedPadding',
    'AnimatedPositioned',
    'AnimatedSlide',
  ];

  const zeroDurationCheckWidgets = <String>[
    ...curveRequiredWidgets,
    'AnimatedSwitcher',
    'AnimatedCrossFade',
    'TweenAnimationBuilder',
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());
    final isOverlayOrShell =
        rel.startsWith('lib/core/ui/overlays/') || rel.startsWith('lib/core/ui/shells/');

    if (isOverlayOrShell) {
      for (final m in rawShowDialogRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Use showGeneralDialog with explicit transitionDuration and transitionBuilder '
                'instead of raw showDialog for smooth modal transitions.',
          ),
        );
      }
    }

    for (final span in _findCallSpans(clean, 'showGeneralDialog')) {
      final line = lineNumberAtOffset(clean, span.offset);
      if (!transitionDurationRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: line,
            message: 'showGeneralDialog must specify transitionDuration using Motion tokens.',
          ),
        );
      }
      if (!transitionBuilderRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: line,
            message:
                'showGeneralDialog must specify transitionBuilder for smooth enter/exit motion.',
          ),
        );
      } else if (isOverlayOrShell &&
          !curvedAnimRx.hasMatch(span.body) &&
          !curvedAnimRx.hasMatch(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: line,
            message:
                'Overlay transitionBuilder must apply CurvedAnimation or CurveTween '
                'instead of a bare linear animation.',
          ),
        );
      }
    }

    for (final span in _findCallSpans(clean, 'PageRouteBuilder')) {
      final line = lineNumberAtOffset(clean, span.offset);
      if (!transitionDurationRx.hasMatch(span.body) ||
          !reverseTransitionDurationRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: line,
            message:
                'PageRouteBuilder must specify both transitionDuration and '
                'reverseTransitionDuration.',
          ),
        );
      }
      if (!transitionsBuilderRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: line,
            message: 'PageRouteBuilder must specify transitionsBuilder for smooth route movement.',
          ),
        );
      }
    }

    for (final span in _findCallSpans(clean, 'showModalBottomSheet')) {
      if (!sheetAnimationStyleRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset),
            message:
                'showModalBottomSheet must specify sheetAnimationStyle with Motion '
                'durations and curves.',
          ),
        );
      }
    }

    for (final widgetName in curveRequiredWidgets) {
      for (final span in _findCallSpans(clean, widgetName)) {
        if (!curveParamRx.hasMatch(span.body)) {
          violations.add(
            GateViolation(
              ruleId: 'UI-19',
              file: rel,
              line: lineNumberAtOffset(clean, span.offset),
              message: '$widgetName must specify an explicit curve (use Motion.*Curve).',
            ),
          );
        }
      }
    }

    for (final span in _findCallSpans(clean, 'AnimatedSwitcher')) {
      if (!switchInCurveRx.hasMatch(span.body) || !switchOutCurveRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset),
            message: 'AnimatedSwitcher must specify both switchInCurve and switchOutCurve.',
          ),
        );
      }
    }

    for (final span in _findCallSpans(clean, 'AnimatedCrossFade')) {
      if (!firstCurveRx.hasMatch(span.body) || !secondCurveRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-19',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset),
            message: 'AnimatedCrossFade must specify both firstCurve and secondCurve.',
          ),
        );
      }
    }

    for (final widgetName in zeroDurationCheckWidgets) {
      for (final span in _findCallSpans(clean, widgetName)) {
        if (unconditionalZeroDurationRx.hasMatch(span.body)) {
          violations.add(
            GateViolation(
              ruleId: 'UI-19',
              file: rel,
              line: lineNumberAtOffset(clean, span.offset),
              message:
                  '$widgetName must not hardcode duration: Duration.zero. '
                  'Guard reduced motion with a ternary against Motion.* tokens.',
            ),
          );
        }
      }
    }

    if (rel.startsWith('lib/core/ui/') && viewInsetsRx.hasMatch(clean)) {
      for (final span in findBalancedConstructorSpans(clean, 'Padding')) {
        if (bottomInsetPaddingRx.hasMatch(span.body)) {
          violations.add(
            GateViolation(
              ruleId: 'UI-19',
              file: rel,
              line: lineNumberAtOffset(clean, span.offset),
              message:
                  'Use AnimatedPadding with Motion.stateChange/stateChangeCurve for '
                  'keyboard viewInsets bottom padding instead of abrupt Padding.',
            ),
          );
        }
      }
    }

    if (sharedLayerPath(rel).startsWith('lib/features/')) {
      for (final overlayName in const <String>[
        'PosModalSheet',
        'PosSlideOverDrawer',
        'PosAnchoredPopover',
      ]) {
        for (final span in _findCallSpans(clean, overlayName)) {
          final childExpr = _extractTopLevelNamedArg(span.body, 'child');
          if (childExpr == null || childExpr.isEmpty) {
            continue;
          }
          final wrapped =
              childExpr.startsWith('PosSmoothStepSwitcher') ||
              childExpr.startsWith('AnimatedSwitcher') ||
              childExpr.startsWith('AnimatedCrossFade') ||
              childExpr.startsWith('AnimatedSize');
          if (wrapped) {
            continue;
          }
          final identRx = RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$');
          final targetExpr = identRx.hasMatch(childExpr)
              ? (_extractLocalInitializer(clean, childExpr) ?? childExpr)
              : childExpr;
          if (_hasTopLevelConditional(targetExpr)) {
            violations.add(
              GateViolation(
                ruleId: 'UI-19',
                file: rel,
                line: lineNumberAtOffset(clean, span.offset),
                message:
                    '$overlayName child swaps views conditionally without AnimatedSwitcher '
                    'or AnimatedSize. Wrap step/state views with AnimatedSize + AnimatedSwitcher '
                    'and distinct ValueKeys for smooth in-modal transitions.',
              ),
            );
          }
        }
      }

      if (interactiveSurfaceFileRx.hasMatch(rel)) {
        final lines = clean.split('\n');
        for (var i = 0; i < lines.length; i++) {
          if (!collectionElseRx.hasMatch(lines[i])) {
            continue;
          }
          var isStaticLayout = false;
          for (var j = i - 1; j >= 0 && j >= i - 8; j--) {
            if (staticLayoutIfRx.hasMatch(lines[j])) {
              isStaticLayout = true;
              break;
            }
          }
          if (isStaticLayout) {
            continue;
          }
          final nextLine = i + 1 < lines.length ? lines[i + 1].trimLeft() : '';
          final isWidgetBranch = RegExp(
            r'^(?:const\s+)?(?:[A-Z_][A-Za-z0-9_]*\s*\(|for\s*\()',
          ).hasMatch(nextLine);
          if (isWidgetBranch) {
            violations.add(
              GateViolation(
                ruleId: 'UI-19',
                file: rel,
                line: i + 1,
                message:
                    'Collection if/else swaps widgets abruptly inside an interactive overlay/screen. '
                    'Wrap state-driven widget swaps in PosSmoothStepSwitcher or AnimatedSwitcher '
                    'with distinct ValueKeys.',
              ),
            );
          }
        }
      }
    }
  }

  finishGate('UI-19', violations);
}
