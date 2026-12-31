import 'package:pos/domain/entities/store_money_settings.dart';

abstract interface class StoreSettingsPort {
  Future<StoreMoneySettings> requireMoneySettings();
}
