import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';

typedef PinHashVerifier = bool Function(Operator operator, String pin);

bool _constantTimeEquals(String a, String b) {
  if (a.length != b.length) {
    return false;
  }
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}

bool defaultVerifyPinHash(Operator operator, String pin) {
  final salted = Sha256Hasher.digestHex('${operator.id}:$pin');
  final stored = operator.pinHash.toLowerCase();
  return _constantTimeEquals(stored, salted) || _constantTimeEquals(stored, 'sha256:$salted');
}
