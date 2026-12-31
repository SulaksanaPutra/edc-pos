import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'e2e_helpers.dart';

const Map<String, String> _numericCurrencyCodes = <String, String>{'USD': '840', 'IDR': '360'};

Map<String, String> _readFields(String text) {
  final fields = <String, String>{};
  var index = 0;
  while (index < text.length) {
    if (index + 4 > text.length) {
      throw TestFailure('Broken field at $index in $text');
    }
    final tag = text.substring(index, index + 2);
    final length = int.tryParse(text.substring(index + 2, index + 4));
    if (length == null || index + 4 + length > text.length) {
      throw TestFailure('Field $tag has no valid length in $text');
    }
    fields[tag] = text.substring(index + 4, index + 4 + length);
    index += 4 + length;
  }
  return fields;
}

String _checksum(String text) {
  var crc = 0xFFFF;
  for (final byte in utf8.encode(text)) {
    crc ^= byte << 8;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('The QRIS code is valid QRIS text for the store', (tester) async {
    await resetSimulator(cardBalanceMinor: 0);
    await launchAsGuest(tester, screen: kTabletLandscape);
    await addProduct(tester, kTenantId == 'lumina' ? 'Signature Haircut' : 'Butter Croissant');
    final totalMinor = readCartTotalMinor(tester);
    await choosePaymentMethod(tester, 'rail_qris');
    await pumpUntilFound(tester, find.byType(PosQrCanvas));
    await reviewPause('QRIS code on screen');

    final text = tester.widget<PosQrCanvas>(find.byType(PosQrCanvas)).data;
    debugPrint('[E2E] QRIS text: $text');
    final config = (await GetIt.instance<WalRepositoryPort>().getTerminalConfig())!;
    final currency = config.moneySettings.currency;
    final fields = _readFields(text);
    final digits = currency.decimalDigits;
    final amount = digits == 0
        ? '$totalMinor'
        : '${totalMinor ~/ 100}.${(totalMinor % 100).toString().padLeft(digits, '0')}';

    expect(fields.keys.first, '00');
    expect(fields.keys.last, '63');
    expect(fields['00'], '01');
    expect(fields['01'], '12', reason: 'A code with an amount is dynamic');
    expect(fields['53'], _numericCurrencyCodes[currency.code]);
    expect(fields['54'], amount);
    expect(fields['58'], 'ID');
    expect(fields['59'], config.storeName);
    expect(_readFields(fields['26']!).keys, containsAll(<String>['00', '01', '02', '03']));
    expect(fields['63'], _checksum(text.substring(0, text.length - 4)));
  });
}
