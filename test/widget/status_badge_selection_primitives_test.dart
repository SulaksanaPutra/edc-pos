import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_segmented_control.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AegisTheme.light,
    home: Scaffold(
      backgroundColor: AegisColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.all(AegisSpacing.lg), child: child),
      ),
    ),
  );
}

void main() {
  group('AegisStatusPill & AegisCountBadge', () {
    testWidgets('renders all status tones and expands tap target >= 48dp', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          Wrap(
            spacing: AegisSpacing.sm,
            runSpacing: AegisSpacing.sm,
            children: <Widget>[
              for (final tone in AegisStatusTone.values)
                AegisStatusPill(
                  label: tone.name,
                  tone: tone,
                  showChevron: tone == AegisStatusTone.ready,
                  onTap: tone == AegisStatusTone.ready ? () => tapped++ : null,
                ),
            ],
          ),
        ),
      );

      final tappablePill = find.byType(AegisStatusPill).first;
      final size = tester.getSize(tappablePill);
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(tappablePill);
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('AegisCountBadge enforces tabular figures across tones', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Row(
            children: <Widget>[
              AegisCountBadge(label: '12'),
              SizedBox(width: AegisSpacing.sm),
              AegisCountBadge(label: '3', tone: AegisCountBadgeTone.warning),
            ],
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('12'));
      expect(text.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('AegisIconBadge, AegisSegmentedControl, AegisFilterChip', () {
    testWidgets('AegisIconBadge renders icon and initials at exact sizes', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Row(
            children: <Widget>[
              AegisIconBadge(icon: Icons.point_of_sale, size: AegisIconBadgeSize.lg),
              SizedBox(width: AegisSpacing.sm),
              AegisIconBadge(
                initials: 'SP',
                shape: AegisIconBadgeShape.circle,
                size: AegisIconBadgeSize.xl,
                tone: AegisIconBadgeTone.solidPrimary,
              ),
            ],
          ),
        ),
      );

      expect(tester.getSize(find.byType(AegisIconBadge).first), const Size(48, 48));
      expect(tester.getSize(find.byType(AegisIconBadge).last), const Size(64, 64));
      expect(find.text('SP'), findsOneWidget);
    });

    testWidgets('AegisSegmentedControl switches selected option on tap', (tester) async {
      var selected = 'catalog';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return AegisSegmentedControl<String>(
                selectedValue: selected,
                size: AegisSegmentedSize.cashier,
                options: const <AegisSegmentOption<String>>[
                  AegisSegmentOption<String>(value: 'catalog', label: 'Catalog', badgeText: '12'),
                  AegisSegmentOption<String>(value: 'keypad', label: 'Keypad'),
                ],
                onChanged: (value) => setState(() => selected = value),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Keypad'));
      await tester.pumpAndSettle();
      expect(selected, 'keypad');
    });

    testWidgets('AegisFilterChip toggles selection with >= 48dp hit target', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return AegisFilterChip(
                label: 'Coffee',
                selected: selected,
                size: AegisFilterChipSize.compact,
                style: AegisFilterChipStyle.highContrastInk,
                onSelected: (next) => setState(() => selected = next),
              );
            },
          ),
        ),
      );

      final chipFinder = find.byType(AegisFilterChip);
      expect(tester.getSize(chipFinder).height, greaterThanOrEqualTo(48));

      await tester.tap(chipFinder);
      await tester.pumpAndSettle();
      expect(selected, isTrue);
    });
  });
}
