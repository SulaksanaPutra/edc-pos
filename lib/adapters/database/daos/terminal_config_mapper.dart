import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/domain/entities/booking_hours.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/value_objects/money.dart';

TerminalConfig terminalConfigFromRow(TerminalConfigRow row) {
  final moneySettings = StoreMoneySettings.fromJson(_decode(row.moneySettingsJson));
  final bookingHoursJson = row.bookingHoursJson;
  return TerminalConfig(
    terminalId: row.terminalId,
    storeName: row.storeName,
    branchCode: row.branchCode,
    registerLabel: row.registerLabel,
    defaultFloatMinor: Money(row.defaultFloatMinor, moneySettings.currency),
    moneySettings: moneySettings,
    bookingHours: bookingHoursJson == null
        ? null
        : BookingHours.fromJson(_decode(bookingHoursJson)),
    inventoryTrackingEnabled: row.inventoryTrackingEnabled,
  );
}

Map<String, Object?> _decode(String storedJson) {
  final decoded = jsonDecode(storedJson);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('Stored store settings are unreadable');
  }
  return decoded;
}

TerminalConfigsCompanion terminalConfigToCompanion(TerminalConfig config) {
  final bookingHours = config.bookingHours;
  return TerminalConfigsCompanion.insert(
    terminalId: config.terminalId,
    storeName: config.storeName,
    branchCode: config.branchCode,
    registerLabel: config.registerLabel,
    currencyCode: config.moneySettings.currency.code,
    moneySettingsJson: jsonEncode(config.moneySettings.toJson()),
    bookingHoursJson: Value<String?>(
      bookingHours == null ? null : jsonEncode(bookingHours.toJson()),
    ),
    defaultFloatMinor: config.defaultFloatMinor.minor,
    inventoryTrackingEnabled: Value<bool>(config.inventoryTrackingEnabled),
  );
}
