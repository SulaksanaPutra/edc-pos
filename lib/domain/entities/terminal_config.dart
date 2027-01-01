import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/booking_hours.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/value_objects/money.dart';

final class TerminalConfig extends Equatable {
  const TerminalConfig({
    required this.terminalId,
    required this.storeName,
    required this.branchCode,
    required this.registerLabel,
    required this.defaultFloatMinor,
    required this.moneySettings,
    this.bookingHours,
    this.inventoryTrackingEnabled = false,
  });

  factory TerminalConfig.fromJson(Map<String, Object?> json) {
    final moneySettings = StoreMoneySettings.fromJson(
      _req<Map<String, Object?>>(json, 'moneySettings'),
    );
    return TerminalConfig(
      terminalId: _req<String>(json, 'terminalId'),
      storeName: _req<String>(json, 'storeName'),
      branchCode: _req<String>(json, 'branchCode'),
      registerLabel: _req<String>(json, 'registerLabel'),
      defaultFloatMinor: Money(_req<int>(json, 'defaultFloatMinor'), moneySettings.currency),
      moneySettings: moneySettings,
      bookingHours: json['bookingHours'] == null
          ? null
          : BookingHours.fromJson(_req<Map<String, Object?>>(json, 'bookingHours')),
      inventoryTrackingEnabled: (json['inventoryTrackingEnabled'] as bool?) ?? false,
    );
  }

  final String terminalId;
  final String storeName;
  final String branchCode;
  final String registerLabel;
  final Money defaultFloatMinor;
  final StoreMoneySettings moneySettings;
  final BookingHours? bookingHours;
  final bool inventoryTrackingEnabled;

  TerminalConfig copyWith({
    String? terminalId,
    String? storeName,
    String? branchCode,
    String? registerLabel,
    Money? defaultFloatMinor,
    StoreMoneySettings? moneySettings,
    BookingHours? bookingHours,
    bool? inventoryTrackingEnabled,
  }) {
    return TerminalConfig(
      terminalId: terminalId ?? this.terminalId,
      storeName: storeName ?? this.storeName,
      branchCode: branchCode ?? this.branchCode,
      registerLabel: registerLabel ?? this.registerLabel,
      defaultFloatMinor: defaultFloatMinor ?? this.defaultFloatMinor,
      moneySettings: moneySettings ?? this.moneySettings,
      bookingHours: bookingHours ?? this.bookingHours,
      inventoryTrackingEnabled: inventoryTrackingEnabled ?? this.inventoryTrackingEnabled,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'terminalId': terminalId,
      'storeName': storeName,
      'branchCode': branchCode,
      'registerLabel': registerLabel,
      'defaultFloatMinor': defaultFloatMinor.minor,
      'moneySettings': moneySettings.toJson(),
      'bookingHours': bookingHours?.toJson(),
      'inventoryTrackingEnabled': inventoryTrackingEnabled,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[
      terminalId,
      storeName,
      branchCode,
      registerLabel,
      defaultFloatMinor,
      moneySettings,
      bookingHours,
      inventoryTrackingEnabled,
    ];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
