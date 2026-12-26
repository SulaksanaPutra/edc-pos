import 'dart:io';

import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryKeyValueStorage implements KeyValueStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read({required String key}) async => _values[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }
}

void main() {
  group('SqlCipherKeyStore & PRAGMA hardening (DB-01, DB-02, DB-04)', () {
    test('generates, persists, and validates 256-bit hex master key', () async {
      final backing = _InMemoryKeyValueStorage();
      final store = SqlCipherKeyStore(storage: backing);

      final firstKey = await store.getOrCreateHexKey();
      expect(firstKey.length, equals(SqlCipherKeyStore.hexKeyLength));
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(firstKey), isTrue);

      final secondKey = await store.getOrCreateHexKey();
      expect(secondKey, equals(firstKey));

      expect(() => SqlCipherKeyStore.validateHexKey('short-key'), throwsA(isA<FormatException>()));
    });

    test('applies WAL, FULL synchronous, foreign_keys ON, busy_timeout 5000', () async {
      final tempDir = await Directory.systemTemp.createTemp('aegistill_db_');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final dbFile = File('${tempDir.path}/aegis_pragma_test.sqlite');
      final db = AegisDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);

      final snapshot = await db.readPragmaSnapshot();
      expect(snapshot.journalMode, equals('wal'));
      expect(snapshot.synchronous, equals(2));
      expect(snapshot.foreignKeys, equals(1));
      expect(snapshot.busyTimeout, equals(5000));

      await db.checkpointWalTruncate();
    });
  });
}
