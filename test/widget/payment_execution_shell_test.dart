import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/payment_navigation_guard.dart';
import 'package:pos/features/payment_execution/presentation/widgets/payment_hero_card.dart';
import 'package:pos/features/payment_execution/presentation/widgets/saga_stepper.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

const List<PaymentLeg> _sampleLegs = <PaymentLeg>[
  PaymentLeg(
    id: 'leg-1',
    orderId: 'ord-1',
    legIndex: 0,
    tenderType: TenderType.qris,
    amountMinor: Money(55000, idr),
    fsmState: PaymentLegState.held,
    fsmRank: 2,
    serverEventSeq: 1,
    idempotencyKey: 'idem-1',
    createdAtServerMs: 1700000000000,
    updatedAtServerMs: 1700000000000,
  ),
  PaymentLeg(
    id: 'leg-2',
    orderId: 'ord-1',
    legIndex: 1,
    tenderType: TenderType.edcCard,
    amountMinor: Money(56000, idr),
    fsmState: PaymentLegState.inFlight,
    fsmRank: 1,
    serverEventSeq: 2,
    idempotencyKey: 'idem-2',
    createdAtServerMs: 1700000001000,
    updatedAtServerMs: 1700000001000,
  ),
];

void main() {
  test('PaymentNavigationGuard enforces single-flight lock during critical states', () {
    expect(PaymentNavigationGuard.isSingleFlightLocked(legState: PaymentLegState.inFlight), isTrue);
    expect(
      PaymentNavigationGuard.isSingleFlightLocked(legState: PaymentLegState.unknownTimeout),
      isTrue,
    );
    expect(
      PaymentNavigationGuard.isSingleFlightLocked(legState: PaymentLegState.compensating),
      isTrue,
    );
    expect(
      PaymentNavigationGuard.isSingleFlightLocked(
        legState: PaymentLegState.initiated,
        isReadingChip: true,
      ),
      isTrue,
    );
    expect(
      PaymentNavigationGuard.isSingleFlightLocked(legState: PaymentLegState.initiated),
      isFalse,
    );
    expect(
      PaymentNavigationGuard.redirectIfLocked(
        isLocked: true,
        activeRoute: '/payment/edc',
        requestedRoute: '/register',
      ),
      '/payment/edc',
    );
    expect(
      PaymentNavigationGuard.redirectIfLocked(
        isLocked: false,
        activeRoute: '/payment/edc',
        requestedRoute: '/register',
      ),
      isNull,
    );
  });

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders SagaStepper, PaymentHeroCard PopScope lock, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(Spacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SagaStepper(legs: _sampleLegs, activeLegIndex: 1),
                    const SizedBox(height: Spacing.md),
                    PaymentHeroCard(
                      isNavigationLocked: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Authorizing with Card Issuer',
                            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('saga-step-capsule-0')), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('saga-step-capsule-1')), findsOneWidget);
        for (final text in tester.renderObjectList<RenderParagraph>(
          find.descendant(of: find.byType(SagaStepper), matching: find.byType(RichText)),
        )) {
          expect(text.didExceedMaxLines, isFalse, reason: text.text.toPlainText());
        }
        expect(
          find.descendant(of: find.byType(SagaStepper), matching: find.text('Authorizing')),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop),
          findsWidgets,
        );

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
