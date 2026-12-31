import 'package:equatable/equatable.dart';

final class Currency extends Equatable {
  const Currency({
    required this.code,
    required this.symbol,
    required this.decimalDigits,
    required this.groupSeparator,
    required this.decimalSeparator,
  });

  factory Currency.fromJson(Map<String, Object?> json) {
    final code = _req<String>(json, 'code');
    if (!_isoCode.hasMatch(code)) {
      throw FormatException('Invalid currency code "$code"');
    }
    final decimalDigits = _req<int>(json, 'decimalDigits');
    if (decimalDigits < 0 || decimalDigits > maxDecimalDigits) {
      throw FormatException('Invalid decimalDigits $decimalDigits');
    }
    return Currency(
      code: code,
      symbol: _req<String>(json, 'symbol'),
      decimalDigits: decimalDigits,
      groupSeparator: _req<String>(json, 'groupSeparator'),
      decimalSeparator: _req<String>(json, 'decimalSeparator'),
    );
  }

  static const int maxDecimalDigits = 4;
  static final RegExp _isoCode = RegExp(r'^[A-Z]{3}$');

  final String code;
  final String symbol;
  final int decimalDigits;
  final String groupSeparator;
  final String decimalSeparator;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'code': code,
      'symbol': symbol,
      'decimalDigits': decimalDigits,
      'groupSeparator': groupSeparator,
      'decimalSeparator': decimalSeparator,
    };
  }

  @override
  List<Object?> get props => <Object?>[
    code,
    symbol,
    decimalDigits,
    groupSeparator,
    decimalSeparator,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
