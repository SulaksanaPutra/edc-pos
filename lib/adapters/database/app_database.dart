import 'package:aegistill_mpos/adapters/database/daos/pragma_dao.dart';
import 'package:aegistill_mpos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:drift/drift.dart';

class AegisDatabase extends GeneratedDatabase {
  AegisDatabase(super.executor, {this.keyStore, this.targetSchemaVersion = currentSchemaVersion});

  static const int currentSchemaVersion = 1;

  final SqlCipherKeyStore? keyStore;
  final int targetSchemaVersion;
  PragmaDao? _pragmaDao;

  PragmaDao get pragmaDao {
    final existing = _pragmaDao;
    if (existing != null) {
      return existing;
    }
    final created = PragmaDao(this);
    _pragmaDao = created;
    return created;
  }

  @override
  int get schemaVersion => targetSchemaVersion;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const <TableInfo<Table, dynamic>>[];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      final store = keyStore;
      final hexKey = store == null ? null : await store.getOrCreateHexKey();
      await pragmaDao.applyHardeningPragmas(hexKey: hexKey);
    },
    onCreate: (migrator) async {
      await pragmaDao.createSchemaV1();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 1 && to >= 1) {
        await pragmaDao.createSchemaV1();
      }
    },
  );

  Future<PragmaSnapshot> readPragmaSnapshot() => pragmaDao.readPragmaSnapshot();

  Future<void> checkpointWalTruncate() => pragmaDao.checkpointWalTruncate();
}
