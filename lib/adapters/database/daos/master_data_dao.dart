import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:drift/drift.dart';

/// Counts of master data rows currently stored in local SQLite.
class MasterDataCounts {
  const MasterDataCounts({
    required this.hasTerminalConfig,
    required this.operatorCount,
    required this.catalogItemCount,
  });

  final bool hasTerminalConfig;
  final int operatorCount;
  final int catalogItemCount;
}

/// Isolates master-data provisioning, hard SQLite repopulation, and guest
/// self-checkout operator seeding strictly inside `lib/adapters/database/daos/` (DB-04).
class MasterDataDao {
  MasterDataDao(this._db);

  /// Canonical deterministic operator ID for Guest Self-Checkout sessions.
  static const String guestOperatorId = '00000000-0000-0000-0000-000000000099';

  /// Canonical guest operator profile persisted with `is_active = 0` so it
  /// satisfies `shift_sessions` FK constraints without appearing in staff pickers.
  static const Operator guestOperator = Operator(
    id: guestOperatorId,
    displayName: 'Guest Self-Checkout',
    shortName: 'Guest',
    role: OperatorRole.cashier,
    pinHash: 'guest:self-checkout-no-pin',
    isActive: false,
  );

  /// Strict child-to-parent table deletion order honoring `PRAGMA foreign_keys = ON`.
  static const List<String> _fkSafeDeleteOrder = <String>[
    'offline_queue_items',
    'exception_events',
    'eod_reconciliations',
    'refund_records',
    'ledger_entries',
    'payment_legs',
    'order_line_items',
    'orders',
    'shift_sessions',
    'catalog_items',
    'operators',
    'terminal_configs',
  ];

  final AegisDatabase _db;

  /// Upserts master data (`terminal_configs`, `operators`, `catalog_items`)
  /// inside a single atomic SQLite transaction without disturbing active shifts.
  Future<void> upsertMasterData({
    TerminalConfig? config,
    List<Operator> operators = const <Operator>[],
    List<CatalogItem> catalogItems = const <CatalogItem>[],
  }) async {
    await _db.transaction(() async {
      if (config != null) {
        await _upsertTerminalConfig(config);
      }
      for (final op in operators) {
        await _upsertOperator(op);
      }
      for (final item in catalogItems) {
        await _upsertCatalogItem(item);
      }
    });
  }

  /// Atomically wipes all local SQLite tables in FK-safe order, inserts fresh
  /// master data fetched from the API, and truncates the WAL journal.
  Future<void> hardRepopulateMasterData({
    TerminalConfig? config,
    List<Operator> operators = const <Operator>[],
    List<CatalogItem> catalogItems = const <CatalogItem>[],
  }) async {
    await _db.transaction(() async {
      for (final tableName in _fkSafeDeleteOrder) {
        await _db.customStatement('DELETE FROM $tableName');
      }
      if (config != null) {
        await _upsertTerminalConfig(config);
      }
      for (final op in operators) {
        await _upsertOperator(op);
      }
      for (final item in catalogItems) {
        await _upsertCatalogItem(item);
      }
    });
    await _db.checkpointWalTruncate();
  }

  /// Ensures the hidden Guest Self-Checkout operator row and a terminal config
  /// row exist so self-checkout sessions satisfy all SQLite foreign keys.
  Future<TerminalConfig> ensureGuestSelfCheckoutReady() async {
    return _db.transaction(() async {
      await _upsertOperator(guestOperator);
      final configRows = await _db.customSelect('SELECT * FROM terminal_configs LIMIT 1').get();
      if (configRows.isNotEmpty) {
        final row = configRows.first;
        return TerminalConfig(
          terminalId: row.read<String>('terminal_id'),
          storeName: row.read<String>('store_name'),
          branchCode: row.read<String>('branch_code'),
          registerLabel: row.read<String>('register_label'),
          defaultFloatMinor: row.read<int>('default_float_minor'),
          inventoryTrackingEnabled: row.read<int>('inventory_tracking_enabled') == 1,
        );
      }
      const fallbackConfig = TerminalConfig(
        terminalId: 'KIOSK-SCO-01',
        storeName: 'AegisTill Self-Checkout',
        branchCode: 'SCO-01',
        registerLabel: 'Self-Checkout',
        defaultFloatMinor: 0,
      );
      await _upsertTerminalConfig(fallbackConfig);
      return fallbackConfig;
    });
  }

  /// Reads current master data record counts from SQLite.
  Future<MasterDataCounts> readMasterDataCounts() async {
    final configRow = await _db
        .customSelect('SELECT COUNT(*) AS cnt FROM terminal_configs')
        .getSingle();
    final opRow = await _db
        .customSelect('SELECT COUNT(*) AS cnt FROM operators WHERE is_active = 1')
        .getSingle();
    final catRow = await _db
        .customSelect('SELECT COUNT(*) AS cnt FROM catalog_items WHERE is_active = 1')
        .getSingle();
    return MasterDataCounts(
      hasTerminalConfig: configRow.read<int>('cnt') > 0,
      operatorCount: opRow.read<int>('cnt'),
      catalogItemCount: catRow.read<int>('cnt'),
    );
  }

  Future<void> _upsertTerminalConfig(TerminalConfig config) async {
    await _db.customInsert(
      'INSERT OR REPLACE INTO terminal_configs ( '
      'terminal_id, store_name, branch_code, register_label, '
      'default_float_minor, inventory_tracking_enabled'
      ' ) VALUES (?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(config.terminalId),
        Variable.withString(config.storeName),
        Variable.withString(config.branchCode),
        Variable.withString(config.registerLabel),
        Variable.withInt(config.defaultFloatMinor),
        Variable.withInt(config.inventoryTrackingEnabled ? 1 : 0),
      ],
    );
  }

  Future<void> _upsertOperator(Operator op) async {
    await _db.customInsert(
      'INSERT OR REPLACE INTO operators ( '
      'id, display_name, short_name, role, pin_hash, is_active'
      ' ) VALUES (?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(op.id),
        Variable.withString(op.displayName),
        Variable.withString(op.shortName),
        Variable.withString(op.role.wireValue),
        Variable.withString(op.pinHash),
        Variable.withInt(op.isActive ? 1 : 0),
      ],
    );
  }

  Future<void> _upsertCatalogItem(CatalogItem item) async {
    await _db.customInsert(
      'INSERT OR REPLACE INTO catalog_items ( '
      'id, sku, name, category, unit_price_minor, stock_count, is_active'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(item.id),
        Variable.withString(item.sku),
        Variable.withString(item.name),
        Variable.withString(item.category.wireValue),
        Variable.withInt(item.unitPriceMinor),
        Variable<int>(item.stockCount),
        Variable.withInt(item.isActive ? 1 : 0),
      ],
    );
  }
}
