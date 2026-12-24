import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/payment_execution/application/payment_navigation_guard.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/aegis_payment_hero_card.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/aegis_saga_stepper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const List<PaymentLeg> _sampleLegs = <PaymentLeg>[
  PaymentLeg(
    id: 'leg-1',
    orderId: 'ord-1',
    legIndex: 0,
    tenderType: TenderType.qris,
    amountMinor: 55000,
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
    amountMinor: 56000,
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
      'renders AegisSagaStepper, AegisPaymentHeroCard PopScope lock, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(AegisSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const AegisSagaStepper(legs: _sampleLegs, activeLegIndex: 1),
                    const SizedBox(height: AegisSpacing.md),
                    AegisPaymentHeroCard(
                      isNavigationLocked: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            'Authorizing with Card Issuer',
                            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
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
        expect(
          find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop),
          findsWidgets,
        );

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
