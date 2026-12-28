import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PanMasker.mask', () {
    test('formats 16-digit PAN as BIN******LAST4', () {
      expect(PanMasker.mask('4811111111111114'), equals('481111******1114'));
    });

    test('strips separators before masking', () {
      expect(PanMasker.mask('4811-1111 1111-1114'), equals('481111******1114'));
    });

    test('masks short strings without throwing', () {
      expect(PanMasker.mask('1234'), equals('******1234'));
      expect(PanMasker.mask('123456789'), equals('******6789'));
      expect(PanMasker.mask(''), equals('******'));
    });
  });

  group('PanMasker.sanitize', () {
    test('redacts raw 13-19 digit PANs with or without separators', () {
      final sanitized = PanMasker.sanitize(
        'Auth card 4811 1111 1111 1114 and 5412345678901234 approved',
      );
      expect(sanitized, isNot(contains('4811')));
      expect(sanitized, isNot(contains('5412345678901234')));
      expect(sanitized, contains('[REDACTED_PAN]'));
    });

    test('redacts Track-2 data', () {
      final sanitized = PanMasker.sanitize('TRK=;4811111111111114=26121010000012345?');
      expect(sanitized, isNot(contains('4811111111111114')));
      expect(sanitized, contains('[REDACTED_TRACK2]'));
    });

    test('redacts CVV, PIN blocks, and raw PINs', () {
      final sanitized = PanMasker.sanitize('cvv=123 pinBlock=A1B2C3D4E5F60718 rawPin: 482910');
      expect(sanitized, isNot(contains('123')));
      expect(sanitized, isNot(contains('A1B2C3D4E5F60718')));
      expect(sanitized, isNot(contains('482910')));
      expect(sanitized, contains('[REDACTED_CVV]'));
      expect(sanitized, contains('[REDACTED_PIN]'));
    });

    test('preserves short non-sensitive IDs and amounts', () {
      const message = 'Order #202612014092 amountMinor=163836 status=PAID';
      expect(PanMasker.sanitize(message), equals(message));
    });
  });
}
