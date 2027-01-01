import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_segmented_control.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';

import '../unit/support/store_money_fixtures.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    builder: idrMoneyBuilder,
    theme: PosTheme.light,
    home: Scaffold(
      backgroundColor: PosColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(padding: EdgeInsets.all(Spacing.lg), child: child),
      ),
    ),
  );
}

void main() {
  group('PosStatusPill & PosCountBadge', () {
    testWidgets('renders all status tones and expands tap target >= 48dp', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        _wrap(
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: <Widget>[
              for (final tone in StatusTone.values)
                PosStatusPill(
                  label: tone.name,
                  tone: tone,
                  showChevron: tone == StatusTone.ready,
                  onTap: tone == StatusTone.ready ? () => tapped++ : null,
                ),
            ],
          ),
        ),
      );

      final tappablePill = find.byType(PosStatusPill).first;
      final size = tester.getSize(tappablePill);
      expect(size.height, greaterThanOrEqualTo(48));

      await tester.tap(tappablePill);
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('PosCountBadge enforces tabular figures across tones', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Row(
            children: <Widget>[
              const PosCountBadge(label: '12'),
              SizedBox(width: Spacing.sm),
              const PosCountBadge(label: '3', tone: CountBadgeTone.warning),
            ],
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('12'));
      expect(text.style?.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });

  group('PosIconBadge, PosSegmentedControl, PosFilterChip', () {
    testWidgets('PosIconBadge renders icon and initials at exact sizes', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Row(
            children: <Widget>[
              const PosIconBadge(icon: LucideIcons.store, size: IconBadgeSize.lg),
              SizedBox(width: Spacing.sm),
              const PosIconBadge(
                initials: 'SP',
                shape: IconBadgeShape.circle,
                size: IconBadgeSize.xl,
                tone: IconBadgeTone.solidPrimary,
              ),
            ],
          ),
        ),
      );

      expect(tester.getSize(find.byType(PosIconBadge).first), const Size(48, 48));
      expect(tester.getSize(find.byType(PosIconBadge).last), const Size(64, 64));
      expect(find.text('SP'), findsOneWidget);
    });

    testWidgets('PosSegmentedControl switches selected option on tap', (tester) async {
      var selected = 'catalog';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return PosSegmentedControl<String>(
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

    testWidgets('PosSegmentedControl never darkens while the selection moves', (tester) async {
      var selected = 'catalog';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => PosSegmentedControl<String>(
              selectedValue: selected,
              options: const <SegmentOption<String>>[
                SegmentOption<String>(value: 'catalog', label: 'Catalog'),
                SegmentOption<String>(value: 'keypad', label: 'Keypad'),
              ],
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      );
      final labelPosition = tester.getTopLeft(find.text('Catalog'));

      await tester.tap(find.text('Keypad'));
      await tester.pump();
      await tester.pump(Motion.stateChange ~/ 2);

      final segments = tester.widgetList<DecoratedBox>(
        find.descendant(of: find.byType(AnimatedContainer), matching: find.byType(DecoratedBox)),
      );
      expect(segments, hasLength(2));
      for (final segment in segments) {
        final color = (segment.decoration as BoxDecoration).color;
        expect(color?.withValues(alpha: 1), PosColors.surfaceContainer);
        expect(color?.a, inExclusiveRange(0, 1));
      }
      expect(tester.getTopLeft(find.text('Catalog')).dy, labelPosition.dy);
      await tester.pumpAndSettle();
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
