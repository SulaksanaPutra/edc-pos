import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';

/// Signature for verifying a 6-digit operator PIN against a salted hash.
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

/// Default salted SHA-256 PIN verifier compatible with raw hex and `sha256:` prefixes.
bool defaultVerifyPinHash(Operator operator, String pin) {
  final salted = Sha256Hasher.digestHex('${operator.id}:$pin');
  final stored = operator.pinHash.toLowerCase();
  return _constantTimeEquals(stored, salted) || _constantTimeEquals(stored, 'sha256:$salted');
}
