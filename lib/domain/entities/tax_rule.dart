import 'package:equatable/equatable.dart';

final class TaxRule extends Equatable {
  const TaxRule({required this.label, required this.basisPoints});

  factory TaxRule.fromJson(Map<String, Object?> json) {
    final basisPoints = _req<int>(json, 'basisPoints');
    if (basisPoints < 0) {
      throw const FormatException('Tax basisPoints must not be negative');
    }
    return TaxRule(label: _req<String>(json, 'label'), basisPoints: basisPoints);
  }

  final String label;
  final int basisPoints;

  String get percentLabel {
    final whole = basisPoints ~/ 100;
    final tenths = basisPoints % 100 ~/ 10;
    final hundredths = basisPoints % 10;
    if (tenths == 0 && hundredths == 0) {
      return '$whole%';
    }
    return hundredths == 0 ? '$whole.$tenths%' : '$whole.$tenths$hundredths%';
  }

  String get displayLabel => '$label $percentLabel';

  Map<String, Object?> toJson() => <String, Object?>{'label': label, 'basisPoints': basisPoints};

  @override
  List<Object?> get props => <Object?>[label, basisPoints];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
