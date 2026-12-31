import 'package:flutter/widgets.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/financial/money_formatter.dart';

class StoreMoneyScope extends InheritedWidget {
  const StoreMoneyScope({required this.settings, required super.child, super.key});

  final StoreMoneySettings settings;

  static StoreMoneySettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StoreMoneyScope>();
    assert(scope != null, 'StoreMoneyScope is missing');
    return scope!.settings;
  }

  @override
  bool updateShouldNotify(StoreMoneyScope oldWidget) => settings != oldWidget.settings;
}

extension StoreMoneyContext on BuildContext {
  StoreMoneySettings get storeMoney => StoreMoneyScope.of(this);

  String formatMoney(int minor, {bool showPlusSign = false}) =>
      MoneyFormatter.format(minor, storeMoney.currency, showPlusSign: showPlusSign);
}
