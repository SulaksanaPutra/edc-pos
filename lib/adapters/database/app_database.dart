import 'package:drift/drift.dart';
import 'package:pos/adapters/database/daos/pragma_dao.dart';
import 'package:pos/adapters/database/database_tables.dart';
import 'package:pos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Currencies,
    TerminalConfigs,
    Operators,
    CatalogCategories,
    CatalogItems,
    ShiftSessions,
    Orders,
    OrderLineItems,
    PaymentLegs,
    LedgerEntries,
    RefundRecords,
    OfflineQueueItems,
    ExceptionEvents,
    EodReconciliations,
  ],
)
class PosDatabase extends _$PosDatabase {
  PosDatabase(super.executor, {this.keyStore, this.targetSchemaVersion = currentSchemaVersion});

  static const int currentSchemaVersion = 7;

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
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      final store = keyStore;
      final hexKey = store == null ? null : await store.getOrCreateHexKey();
      await pragmaDao.applyHardeningPragmas(hexKey: hexKey);
    },
    onCreate: (migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 1 && to >= 1) {
        await migrator.createAll();
        return;
      }
      if (from < 2 && to >= 2) {
        await migrator.addColumn(orders, orders.heldCouponJson);
        await migrator.addColumn(orders, orders.heldBookingJson);
      }
      if (from < 3 && to >= 3) {
        await migrator.alterTable(
          TableMigration(
            orders,
            newColumns: <GeneratedColumn<Object>>[
              orders.resellerId,
              orders.resellerBookingJson,
              orders.resellerBookingCode,
              orders.depositPaidMinor,
            ],
          ),
        );
      } else if (from < 4 && to >= 4) {
        await migrator.addColumn(orders, orders.resellerBookingJson);
        await migrator.addColumn(orders, orders.resellerBookingCode);
      }
      if (from < 5 && to >= 5) {
        await migrator.addColumn(terminalConfigs, terminalConfigs.bookingHoursJson);
      }
      if (from < 6 && to >= 6) {
        if (from >= 3) {
          await migrator.addColumn(orders, orders.depositPaidMinor);
        }
        await migrator.alterTable(TableMigration(ledgerEntries));
      }
      if (from < 7 && to >= 7) {
        await migrator.alterTable(TableMigration(refundRecords));
      }
    },
  );

  Future<PragmaSnapshot> readPragmaSnapshot() => pragmaDao.readPragmaSnapshot();

  Future<void> checkpointWalTruncate() => pragmaDao.checkpointWalTruncate();
}
