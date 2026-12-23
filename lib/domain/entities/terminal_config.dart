import 'package:equatable/equatable.dart';

class TerminalConfig extends Equatable {
  const TerminalConfig({
    required this.terminalId,
    required this.storeName,
    required this.branchCode,
    required this.registerLabel,
    required this.defaultFloatMinor,
    this.inventoryTrackingEnabled = false,
  });

  factory TerminalConfig.fromJson(Map<String, dynamic> json) {
    return TerminalConfig(
      terminalId: json['terminalId'] as String,
      storeName: json['storeName'] as String,
      branchCode: json['branchCode'] as String,
      registerLabel: json['registerLabel'] as String,
      defaultFloatMinor: json['defaultFloatMinor'] as int,
      inventoryTrackingEnabled: (json['inventoryTrackingEnabled'] as bool?) ?? false,
    );
  }

  final String terminalId;
  final String storeName;
  final String branchCode;
  final String registerLabel;
  final int defaultFloatMinor;
  final bool inventoryTrackingEnabled;

  TerminalConfig copyWith({
    String? terminalId,
    String? storeName,
    String? branchCode,
    String? registerLabel,
    int? defaultFloatMinor,
    bool? inventoryTrackingEnabled,
  }) {
    return TerminalConfig(
      terminalId: terminalId ?? this.terminalId,
      storeName: storeName ?? this.storeName,
      branchCode: branchCode ?? this.branchCode,
      registerLabel: registerLabel ?? this.registerLabel,
      defaultFloatMinor: defaultFloatMinor ?? this.defaultFloatMinor,
      inventoryTrackingEnabled: inventoryTrackingEnabled ?? this.inventoryTrackingEnabled,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, Object?>{
      'terminalId': terminalId,
      'storeName': storeName,
      'branchCode': branchCode,
      'registerLabel': registerLabel,
      'defaultFloatMinor': defaultFloatMinor,
      'inventoryTrackingEnabled': inventoryTrackingEnabled,
    };
  }

  @override
  List<Object?> get props => <Object?>[
    terminalId,
    storeName,
    branchCode,
    registerLabel,
    defaultFloatMinor,
    inventoryTrackingEnabled,
  ];
}
