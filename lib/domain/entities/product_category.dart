import 'package:equatable/equatable.dart';

class ProductCategory extends Equatable {
  const ProductCategory({required this.id, required this.name});

  factory ProductCategory.fromJson(Map<String, Object?> json) {
    return ProductCategory(id: _req<String>(json, 'id'), name: _req<String>(json, 'name'));
  }

  final String id;
  final String name;

  ProductCategory copyWith({String? id, String? name}) {
    return ProductCategory(id: id ?? this.id, name: name ?? this.name);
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
