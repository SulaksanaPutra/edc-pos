import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('The bottom bar button shows its full label', (tester) async {
    requireStore('lumina');
    await launchAsGuest(tester, screen: kTabletPortrait);
    await addProduct(tester, 'Signature Haircut');
    final dock = find.byKey(const ValueKey<String>('pos-bottom-cart-dock'));
    final button = find.byKey(const ValueKey<String>('pos-review-cart-btn'));

    for (final (language, label) in <(String, String)>[
      ('en', 'Review Treatments'),
      ('id', 'Cek Treatment'),
    ]) {
      await tapKey(tester, 'change-language-button');
      await tapKey(tester, 'language-option-$language');
      for (final screen in <Size>[kTabletPortrait, kPhonePortrait]) {
        await turnScreen(tester, screen);
        await reviewPause('$label at ${screen.width.toInt()} wide');
        expect(tester.takeException(), isNull, reason: 'No layout overflow');
        final text = find.descendant(of: button, matching: find.text(label));
        expect(text, findsOneWidget);
        expect(
          tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
          isFalse,
          reason: '"$label" is cut off at ${screen.width.toInt()} wide',
        );
        final total = find.descendant(of: dock, matching: find.byType(PosCurrencyText));
        expect(
          tester.getRect(total).right,
          lessThanOrEqualTo(tester.getRect(button).left),
          reason: 'The total does not run into the button',
        );
      }
    }
  });
}
