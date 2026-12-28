import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/product_category.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/operator_role.dart';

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

class MasterDataDao {
  MasterDataDao(this._db);

  static const String guestOperatorId = '00000000-0000-0000-0000-000000000099';

  static const Operator guestOperator = Operator(
    id: guestOperatorId,
    displayName: 'Guest Self-Checkout',
    shortName: 'Guest',
    role: OperatorRole.cashier,
    pinHash: 'guest:self-checkout-no-pin',
    isActive: false,
  );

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
    'catalog_categories',
    'operators',
    'terminal_configs',
  ];

  final PosDatabase _db;

  Future<void> upsertMasterData({
    TerminalConfig? config,
    List<Operator> operators = const <Operator>[],
    List<ProductCategory> categories = const <ProductCategory>[],
    List<CatalogItem> catalogItems = const <CatalogItem>[],
  }) async {
    await _db.transaction(() async {
      if (config != null) {
        await _upsertTerminalConfig(config);
      }
      for (final op in operators) {
        await _upsertOperator(op);
      }
      for (final category in categories) {
        await _upsertCategory(category);
      }
      for (final item in catalogItems) {
        await _upsertCatalogItem(item);
      }
    });
  }

  Future<void> hardRepopulateMasterData({
    TerminalConfig? config,
    List<Operator> operators = const <Operator>[],
    List<ProductCategory> categories = const <ProductCategory>[],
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
      for (final category in categories) {
        await _upsertCategory(category);
      }
      for (final item in catalogItems) {
        await _upsertCatalogItem(item);
      }
    });
    await _db.checkpointWalTruncate();
  }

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
        storeName: 'POS Self-Checkout',
        branchCode: 'SCO-01',
        registerLabel: 'Self-Checkout',
        defaultFloatMinor: 0,
      );
      await _upsertTerminalConfig(fallbackConfig);
      return fallbackConfig;
    });
  }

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
      'INSERT INTO terminal_configs ( '
      'terminal_id, store_name, branch_code, register_label, '
      'default_float_minor, inventory_tracking_enabled'
      ' ) VALUES (?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(terminal_id) DO UPDATE SET '
      'store_name = excluded.store_name, '
      'branch_code = excluded.branch_code, '
      'register_label = excluded.register_label, '
      'default_float_minor = excluded.default_float_minor, '
      'inventory_tracking_enabled = excluded.inventory_tracking_enabled',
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
      'INSERT INTO operators ( '
      'id, display_name, short_name, role, pin_hash, is_active'
      ' ) VALUES (?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET '
      'display_name = excluded.display_name, '
      'short_name = excluded.short_name, '
      'role = excluded.role, '
      'pin_hash = excluded.pin_hash, '
      'is_active = excluded.is_active',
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

  Future<void> _upsertCategory(ProductCategory category) async {
    await _db.customInsert(
      'INSERT INTO catalog_categories (id, name) VALUES (?, ?) '
      'ON CONFLICT(id) DO UPDATE SET '
      'name = excluded.name',
      variables: <Variable<Object>>[
        Variable.withString(category.id),
        Variable.withString(category.name),
      ],
    );
  }

  Future<void> _upsertCatalogItem(CatalogItem item) async {
    await _db.customInsert(
      'INSERT INTO catalog_items ( '
      'id, sku, name, category_id, category_name, unit_price_minor, thumbnail_url, stock_count, is_active'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET '
      'sku = excluded.sku, '
      'name = excluded.name, '
      'category_id = excluded.category_id, '
      'category_name = excluded.category_name, '
      'unit_price_minor = excluded.unit_price_minor, '
      'thumbnail_url = excluded.thumbnail_url, '
      'stock_count = excluded.stock_count, '
      'is_active = excluded.is_active',
      variables: <Variable<Object>>[
        Variable.withString(item.id),
        Variable.withString(item.sku),
        Variable.withString(item.name),
        Variable.withString(item.categoryId),
        Variable.withString(item.categoryName),
        Variable.withInt(item.unitPriceMinor),
        Variable<String>(item.thumbnailUrl),
        Variable<int>(item.stockCount),
        Variable.withInt(item.isActive ? 1 : 0),
      ],
    );
  }
}
