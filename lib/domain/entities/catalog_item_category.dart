import 'package:equatable/equatable.dart';

final class CatalogItemCategory extends Equatable {
  const CatalogItemCategory({required this.id, required this.name});

  factory CatalogItemCategory.fromJson(Map<String, Object?> json) {
    return CatalogItemCategory(id: _req<String>(json, 'id'), name: _req<String>(json, 'name'));
  }

  final String id;
  final String name;

  CatalogItemCategory copyWith({String? id, String? name}) {
    return CatalogItemCategory(id: id ?? this.id, name: name ?? this.name);
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{'id': id, 'name': name};
  }

  @override
  List<Object?> get props => <Object?>[id, name];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
