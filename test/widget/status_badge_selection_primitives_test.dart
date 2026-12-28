import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/count_badge.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/segmented_control.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: PosTheme.light,
    home: Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.all(Spacing.lg), child: child),
      ),
    ),
  );
}

void main() {
  group('StatusPill & CountBadge', () {
    testWidgets('renders all status tones and expands tap target >= 48dp', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: <Widget>[
              for (final tone in StatusTone.values)
                StatusPill(
                  label: tone.name,
                  tone: tone,
                  showChevron: tone == StatusTone.ready,
                  onTap: tone == StatusTone.ready ? () => tapped++ : null,
                ),
            ],
          ),
        ),
      );

      final tappablePill = find.byType(StatusPill).first;
      final size = tester.getSize(tappablePill);
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(tappablePill);
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('CountBadge enforces tabular figures across tones', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Row(
            children: <Widget>[
              CountBadge(label: '12'),
              SizedBox(width: Spacing.sm),
              CountBadge(label: '3', tone: CountBadgeTone.warning),
            ],
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('12'));
      expect(text.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('IconBadge, SegmentedControl, PosFilterChip', () {
    testWidgets('IconBadge renders icon and initials at exact sizes', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Row(
            children: <Widget>[
              IconBadge(icon: LucideIcons.store, size: IconBadgeSize.lg),
              SizedBox(width: Spacing.sm),
              IconBadge(
                initials: 'SP',
                shape: IconBadgeShape.circle,
                size: IconBadgeSize.xl,
                tone: IconBadgeTone.solidPrimary,
              ),
            ],
          ),
        ),
      );

      expect(tester.getSize(find.byType(IconBadge).first), const Size(48, 48));
      expect(tester.getSize(find.byType(IconBadge).last), const Size(64, 64));
      expect(find.text('SP'), findsOneWidget);
    });

    testWidgets('SegmentedControl switches selected option on tap', (tester) async {
      var selected = 'catalog';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return SegmentedControl<String>(
                selectedValue: selected,
                size: SegmentedSize.cashier,
                options: const <SegmentOption<String>>[
                  SegmentOption<String>(value: 'catalog', label: 'Catalog', badgeText: '12'),
                  SegmentOption<String>(value: 'keypad', label: 'Keypad'),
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

    testWidgets('PosFilterChip toggles selection with >= 48dp hit target', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return PosFilterChip(
                label: 'Coffee',
                selected: selected,
                size: PosFilterChipSize.compact,
                style: PosFilterChipStyle.highContrastInk,
                onSelected: (next) => setState(() => selected = next),
              );
            },
          ),
        ),
      );

      final chipFinder = find.byType(PosFilterChip);
      expect(tester.getSize(chipFinder).height, greaterThanOrEqualTo(48));

      await tester.tap(chipFinder);
      await tester.pumpAndSettle();
      expect(selected, isTrue);
    });
  });
}
