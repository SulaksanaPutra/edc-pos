import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:not_static_icons/not_static_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  testWidgets(
    'PosAnimatedIcon renders AnimatedSVGIcon for all mapped container and loading icons',
    (tester) async {
      const mappedIcons = <IconData>[
        LucideIcons.circleCheck,
        LucideIcons.nfc,
        LucideIcons.cpu,
        LucideIcons.clock,
        LucideIcons.triangleAlert,
        LucideIcons.layers,
        LucideIcons.cloudUpload,
        LucideIcons.hourglass,
        LucideIcons.shieldAlert,
        LucideIcons.headset,
        LucideIcons.scanQrCode,
        LucideIcons.shoppingCart,
        LucideIcons.searchX,
        LucideIcons.shoppingBag,
        LucideIcons.circlePause,
        LucideIcons.timerOff,
        LucideIcons.cloudOff,
        LucideIcons.cameraOff,
        LucideIcons.videoOff,
        LucideIcons.circleAlert,
        LucideIcons.info,
        LucideIcons.loaderCircle,
      ];

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: Wrap(
              children: mappedIcons
                  .map(
                    (icon) =>
                        PosAnimatedIcon(icon, size: PosIconSize.xxl, color: PosColors.primary),
                  )
                  .toList(),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate((w) => w is AnimatedSVGIcon),
        findsNWidgets(mappedIcons.length),
      );
    },
  );

  testWidgets('PosAnimatedIcon disables looping when MediaQuery.disableAnimations is true', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: const Scaffold(
            body: Center(
              child: PosAnimatedIcon(
                LucideIcons.loaderCircle,
                size: PosIconSize.xxl,
                color: PosColors.primary,
                loop: true,
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final loader = tester.widget<LoaderCircleIcon>(find.byType(LoaderCircleIcon));
    expect(loader.infiniteLoop, isFalse);
  });

  testWidgets('PosIconBadge uses PosAnimatedIcon when animate is true and static Icon when false', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: Column(
            children: <Widget>[
              PosIconBadge(icon: LucideIcons.circleCheck, animate: true),
              PosIconBadge(icon: LucideIcons.creditCard),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(PosAnimatedIcon), findsOneWidget);
    expect(find.byIcon(LucideIcons.creditCard), findsOneWidget);
  });

  testWidgets('PosAnimatedIcon applies idle nudge transform when idleNudge is true', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const Scaffold(
          body: Center(
            child: PosAnimatedIcon(
              LucideIcons.shoppingCart,
              size: PosIconSize.xxl,
              color: PosColors.onSurface,
              idleNudge: true,
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 4600));
    expect(find.byType(Transform), findsWidgets);
  });
}
