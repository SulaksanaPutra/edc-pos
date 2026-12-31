import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';

Operator _operator({required String pinHash}) => Operator(
  id: 'OP-1',
  displayName: 'Test Supervisor',
  shortName: 'Test',
  role: OperatorRole.supervisor,
  pinHash: pinHash,
);

void main() {
  const pin = '482915';
  final digest = Sha256Hasher.digestHex('OP-1:$pin');

  test('accepts exactly one of all 1,000,000 six-digit PINs', () {
    final operator = _operator(pinHash: 'sha256:$digest');
    final accepted = <String>[
      for (var i = 0; i < 1000000; i++)
        if (defaultVerifyPinHash(operator, i.toString().padLeft(6, '0')))
          i.toString().padLeft(6, '0'),
    ];
    expect(accepted, const <String>[pin]);
  });

  test('accepts bare and uppercase stored hashes', () {
    expect(defaultVerifyPinHash(_operator(pinHash: digest), pin), isTrue);
    expect(defaultVerifyPinHash(_operator(pinHash: digest.toUpperCase()), pin), isTrue);
  });

  test('rejects malformed PINs, demo hashes, and hashes salted for another operator', () {
    final operator = _operator(pinHash: 'sha256:$digest');
    for (final badPin in const <String>['', '4829', '4829150', ' 482915', 'admin']) {
      expect(defaultVerifyPinHash(operator, badPin), isFalse);
    }
    final otherDigest = Sha256Hasher.digestHex('OP-2:$pin');
    for (final badHash in <String>['', 'sha256:', 'sha256:supervisor_demo', pin, otherDigest]) {
      expect(defaultVerifyPinHash(_operator(pinHash: badHash), pin), isFalse);
      expect(defaultVerifyPinHash(_operator(pinHash: badHash), '123456'), isFalse);
    }
  });
}
