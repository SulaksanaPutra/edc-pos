import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/value_objects/money.dart';

TerminalConfig terminalConfigFromRow(TerminalConfigRow row) {
  final decoded = jsonDecode(row.moneySettingsJson);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Stored money settings are unreadable');
  }
  final moneySettings = StoreMoneySettings.fromJson(decoded);
  return TerminalConfig(
    terminalId: row.terminalId,
    storeName: row.storeName,
    branchCode: row.branchCode,
    registerLabel: row.registerLabel,
    defaultFloatMinor: Money(row.defaultFloatMinor, moneySettings.currency),
    moneySettings: moneySettings,
    inventoryTrackingEnabled: row.inventoryTrackingEnabled,
  );
}

TerminalConfigsCompanion terminalConfigToCompanion(TerminalConfig config) {
  return TerminalConfigsCompanion.insert(
    terminalId: config.terminalId,
    storeName: config.storeName,
    branchCode: config.branchCode,
    registerLabel: config.registerLabel,
    currencyCode: config.moneySettings.currency.code,
    moneySettingsJson: jsonEncode(config.moneySettings.toJson()),
    defaultFloatMinor: config.defaultFloatMinor.minor,
    inventoryTrackingEnabled: Value<bool>(config.inventoryTrackingEnabled),
  );
}
