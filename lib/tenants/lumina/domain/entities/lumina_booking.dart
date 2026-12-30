import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class LuminaBooking extends Equatable {
  const LuminaBooking({
    required this.code,
    required this.clientName,
    required this.stylistName,
    required this.serviceName,
    required this.timeSlot,
    required this.price,
    required this.statusLabel,
  });

  factory LuminaBooking.fromJson(Map<String, Object?> json) {
    final code = _req<String>(json, 'code').trim().toUpperCase();
    final clientName = _req<String>(json, 'clientName').trim();
    final stylistName = _req<String>(json, 'stylistName').trim();
    final serviceName = _req<String>(json, 'serviceName').trim();
    final timeSlot = _req<String>(json, 'timeSlot').trim();
    final priceMinor = _req<int>(json, 'priceMinor');
    final statusLabel = _req<String>(json, 'statusLabel').trim();
    if (code.isEmpty || clientName.isEmpty || serviceName.isEmpty) {
      throw const FormatException('Invalid Lumina booking payload');
    }
    return LuminaBooking(
      code: code,
      clientName: clientName,
      stylistName: stylistName,
      serviceName: serviceName,
      timeSlot: timeSlot,
      price: Money(priceMinor >= 0 ? priceMinor : 0),
      statusLabel: statusLabel,
    );
  }

  final String code;
  final String clientName;
  final String stylistName;
  final String serviceName;
  final String timeSlot;
  final Money price;
  final String statusLabel;

  LuminaBooking copyWith({String? statusLabel}) {
    return LuminaBooking(
      code: code,
      clientName: clientName,
      stylistName: stylistName,
      serviceName: serviceName,
      timeSlot: timeSlot,
      price: price,
      statusLabel: statusLabel ?? this.statusLabel,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'code': code,
    'clientName': clientName,
    'stylistName': stylistName,
    'serviceName': serviceName,
    'timeSlot': timeSlot,
    'priceMinor': price.minor,
    'statusLabel': statusLabel,
  };

  @override
  List<Object?> get props => <Object?>[
    code,
    clientName,
    stylistName,
    serviceName,
    timeSlot,
    price,
    statusLabel,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
