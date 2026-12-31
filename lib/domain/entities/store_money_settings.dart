import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class StoreMoneySettings extends Equatable {
  const StoreMoneySettings({
    required this.currency,
    required this.tax,
    required this.cashRoundingStep,
    required this.quickCash,
    required this.customAmountPresets,
    required this.offlineMaxSingleTicket,
    required this.offlineMaxCumulativeExposure,
  });

  factory StoreMoneySettings.fromJson(Map<String, Object?> json) {
    final currency = Currency.fromJson(_req<Map<String, Object?>>(json, 'currency'));
    return StoreMoneySettings(
      currency: currency,
      tax: TaxRule.fromJson(_req<Map<String, Object?>>(json, 'tax')),
      cashRoundingStep: _positive(json, 'cashRoundingStepMinor', currency),
      quickCash: _positiveList(json, 'quickCashMinor', currency),
      customAmountPresets: _positiveList(json, 'customAmountPresetsMinor', currency),
      offlineMaxSingleTicket: _positive(json, 'offlineMaxSingleTicketMinor', currency),
      offlineMaxCumulativeExposure: _positive(json, 'offlineMaxCumulativeExposureMinor', currency),
    );
  }

  final Currency currency;
  final TaxRule tax;
  final Money cashRoundingStep;
  final List<Money> quickCash;
  final List<Money> customAmountPresets;
  final Money offlineMaxSingleTicket;
  final Money offlineMaxCumulativeExposure;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'currency': currency.toJson(),
      'tax': tax.toJson(),
      'cashRoundingStepMinor': cashRoundingStep.minor,
      'quickCashMinor': quickCash.map((money) => money.minor).toList(growable: false),
      'customAmountPresetsMinor': customAmountPresets
          .map((money) => money.minor)
          .toList(growable: false),
      'offlineMaxSingleTicketMinor': offlineMaxSingleTicket.minor,
      'offlineMaxCumulativeExposureMinor': offlineMaxCumulativeExposure.minor,
    };
  }

  @override
  List<Object?> get props => <Object?>[
    currency,
    tax,
    cashRoundingStep,
    quickCash,
    customAmountPresets,
    offlineMaxSingleTicket,
    offlineMaxCumulativeExposure,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

Money _positive(Map<String, Object?> json, String key, Currency currency) =>
    _positiveMoney(_req<int>(json, key), key, currency);

List<Money> _positiveList(Map<String, Object?> json, String key, Currency currency) {
  return List<Money>.unmodifiable(
    _req<List<Object?>>(json, key).map((value) {
      if (value is int) {
        return _positiveMoney(value, key, currency);
      }
      throw FormatException('Invalid entry in $key');
    }),
  );
}

Money _positiveMoney(int minor, String key, Currency currency) {
  if (minor <= 0) {
    throw FormatException('$key must be greater than zero');
  }
  return Money(minor, currency);
}
