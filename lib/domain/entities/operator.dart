import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:equatable/equatable.dart';

class Operator extends Equatable {
  const Operator({
    required this.id,
    required this.displayName,
    required this.shortName,
    required this.role,
    required this.pinHash,
    this.isActive = true,
  });

  factory Operator.fromJson(Map<String, Object?> json) {
    return Operator(
      id: _req<String>(json, 'id'),
      displayName: _req<String>(json, 'displayName'),
      shortName: _req<String>(json, 'shortName'),
      role: OperatorRole.fromWireValue(_req<String>(json, 'role')),
      pinHash: _req<String>(json, 'pinHash'),
      isActive: (json['isActive'] as bool?) ?? true,
    );
  }

  final String id;
  final String displayName;
  final String shortName;
  final OperatorRole role;
  final String pinHash;
  final bool isActive;

  Operator copyWith({
    String? id,
    String? displayName,
    String? shortName,
    OperatorRole? role,
    String? pinHash,
    bool? isActive,
  }) {
    return Operator(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      shortName: shortName ?? this.shortName,
      role: role ?? this.role,
      pinHash: pinHash ?? this.pinHash,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'displayName': displayName,
      'shortName': shortName,
      'role': role.wireValue,
      'pinHash': pinHash,
      'isActive': isActive,
    };
  }

  @override
  List<Object?> get props {
    return <Object?>[id, displayName, shortName, role, pinHash, isActive];
  }
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
