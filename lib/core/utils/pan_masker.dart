abstract final class PanMasker {
  static const String _redactedPan = '[REDACTED_PAN]';
  static const String _redactedTrack2 = '[REDACTED_TRACK2]';
  static const String _redactedCvv = '[REDACTED_CVV]';
  static const String _redactedPin = '[REDACTED_PIN]';

  static final RegExp _nonDigitRx = RegExp(r'\D');
  static final RegExp _track2Rx = RegExp(r';?\d{12,19}=\d{4}[0-9A-Za-z?]*');
  static final RegExp _panCandidateRx = RegExp(r'(?<!\d)(?:\d[ -]?){12,18}\d(?!\d)');
  static final RegExp _cvvRx = RegExp(
    r'''\b(cvv2?|cvc2?|security[\s_-]?code)\b(["'\s:=]+)\d{3,4}\b''',
    caseSensitive: false,
  );
  static final RegExp _pinBlockRx = RegExp(
    r'''\b(pin[\s_-]?block)\b(["'\s:=]+)[0-9A-Fa-f]{8,32}\b''',
    caseSensitive: false,
  );
  static final RegExp _rawPinRx = RegExp(
    r'''\b(raw[\s_-]?pin|pin)\b(["'\s:=]+)\d{4,8}\b''',
    caseSensitive: false,
  );

  static String mask(String rawPan) {
    final digits = rawPan.replaceAll(_nonDigitRx, '');
    if (digits.length < 10) {
      final tail = digits.length <= 4 ? digits : digits.substring(digits.length - 4);
      return '******$tail';
    }
    final bin = digits.substring(0, 6);
    final last4 = digits.substring(digits.length - 4);
    return '$bin******$last4';
  }

  static String sanitize(String input) {
    if (input.isEmpty) {
      return input;
    }
    var output = input.replaceAll(_track2Rx, _redactedTrack2);
    output = output.replaceAllMapped(_panCandidateRx, (Match match) {
      final raw = match.group(0) ?? '';
      final digits = raw.replaceAll(_nonDigitRx, '');
      if (digits.length >= 13 && digits.length <= 19) {
        return _redactedPan;
      }
      return raw;
    });
    output = output.replaceAllMapped(
      _cvvRx,
      (Match match) => '${match.group(1) ?? 'cvv'}${match.group(2) ?? '='}$_redactedCvv',
    );
    output = output.replaceAllMapped(
      _pinBlockRx,
      (Match match) =>
          '${match.group(1) ?? 'pinBlock'}${match.group(2) ?? '='}'
          '$_redactedPin',
    );
    output = output.replaceAllMapped(
      _rawPinRx,
      (Match match) => '${match.group(1) ?? 'pin'}${match.group(2) ?? '='}$_redactedPin',
    );
    return output;
  }
}
