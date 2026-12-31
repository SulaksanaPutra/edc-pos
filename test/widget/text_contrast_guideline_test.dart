import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';

import 'support/text_contrast_guideline.dart';

void main() {
  Future<Evaluation> evaluate(WidgetTester tester, Color color, {bool enabled = true}) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: ColoredBox(
            color: const Color(0xFFFFFFFF),
            child: Center(
              child: Semantics(
                enabled: enabled,
                child: Text(
                  'All checks passed.',
                  style: TextStyle(fontFamily: 'PosSans', fontSize: 15, color: color),
                ),
              ),
            ),
          ),
        ),
      );
      return await posTextContrastGuideline.evaluate(tester);
    } finally {
      semantics.dispose();
    }
  }

  testWidgets('accepts text just above the 4.5 limit', (tester) async {
    expect((await evaluate(tester, const Color(0xFF757575))).passed, isTrue);
  });

  testWidgets('rejects text just below the 4.5 limit', (tester) async {
    final result = await evaluate(tester, const Color(0xFF7A7A7A));
    expect(result.passed, isFalse);
    expect(result.reason, contains('but found 4.29'));
  });

  testWidgets('skips disabled text', (tester) async {
    expect((await evaluate(tester, const Color(0xFFDDDDDD), enabled: false)).passed, isTrue);
  });

  testWidgets('measures the text of a badge, not its border', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(child: PosCountBadge(label: '3')),
        ),
      );
      await expectLater(tester, meetsGuideline(posTextContrastGuideline));
    } finally {
      semantics.dispose();
    }
  });
}
