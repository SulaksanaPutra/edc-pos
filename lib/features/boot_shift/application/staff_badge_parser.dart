import 'package:pos/domain/entities/operator.dart';

Operator? matchStaffBadgeOperator(String rawPayload, List<Operator> operators) {
  final lower = rawPayload.trim().toLowerCase();
  var id = lower;
  const prefixes = <String>['pos:badge:', 'badge:', 'op:'];
  for (final prefix in prefixes) {
    if (lower.startsWith(prefix)) {
      id = lower.substring(prefix.length).trim();
      break;
    }
  }
  if (id.isEmpty) return null;
  for (final operator in operators) {
    if (operator.isActive && operator.id.toLowerCase() == id) {
      return operator;
    }
  }
  return null;
}
