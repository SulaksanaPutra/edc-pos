import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/reseller_sale.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

final class ResellerSalesSummary extends Equatable {
  const ResellerSalesSummary({
    required this.todaySalesMinor,
    required this.todayCommissionMinor,
    required this.sales,
  });

  factory ResellerSalesSummary.fromJson(Map<String, Object?> json, Currency currency) =>
      ResellerSalesSummary(
        todaySalesMinor: _amount(json, 'todaySalesMinor', currency),
        todayCommissionMinor: _amount(json, 'todayCommissionMinor', currency),
        sales: List<ResellerSale>.unmodifiable(<ResellerSale>[
          for (final sale in _req<List<Object?>>(json, 'sales'))
            ResellerSale.fromJson(
              _req<Map<String, Object?>>(<String, Object?>{'sale': sale}, 'sale'),
              currency,
            ),
        ]),
      );

  final Money todaySalesMinor;
  final Money todayCommissionMinor;
  final List<ResellerSale> sales;

  Map<String, Object?> toJson() => <String, Object?>{
    'todaySalesMinor': todaySalesMinor.minor,
    'todayCommissionMinor': todayCommissionMinor.minor,
    'sales': sales.map((sale) => sale.toJson()).toList(growable: false),
  };

  @override
  List<Object?> get props => <Object?>[todaySalesMinor, todayCommissionMinor, sales];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

Money _amount(Map<String, Object?> json, String key, Currency currency) {
  final minor = _req<int>(json, key);
  if (minor < 0) {
    throw FormatException('$key must not be negative');
  }
  return Money(minor, currency);
}
