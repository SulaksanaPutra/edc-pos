import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/currency_dao.dart';
import 'package:pos/adapters/database/daos/terminal_config_mapper.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/operator.dart';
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
    role: OperatorRole.guest,
    pinHash: 'guest:self-checkout-no-pin',
    isActive: false,
  );

  final PosDatabase _db;
  late final CurrencyDao _currencies = CurrencyDao(_db);

  Future<void> upsertMasterData({
    required TerminalConfig config,
    List<Operator> operators = const <Operator>[],
    List<CatalogItemCategory> categories = const <CatalogItemCategory>[],
    List<CatalogItem> catalogItems = const <CatalogItem>[],
  }) async {
    await _db.transaction(() async {
      await _assertCurrencyUnchanged(config);
      await _upsertTerminalConfig(config);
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
    required TerminalConfig config,
    List<Operator> operators = const <Operator>[],
    List<CatalogItemCategory> categories = const <CatalogItemCategory>[],
    List<CatalogItem> catalogItems = const <CatalogItem>[],
  }) async {
    await _db.transaction(() async {
      await _db.delete(_db.offlineQueueItems).go();
      await _db.delete(_db.exceptionEvents).go();
      await _db.delete(_db.eodReconciliations).go();
      await _db.delete(_db.refundRecords).go();
      await _db.delete(_db.ledgerEntries).go();
      await _db.delete(_db.paymentLegs).go();
      await _db.delete(_db.orderLineItems).go();
      await _db.delete(_db.orders).go();
      await _db.delete(_db.shiftSessions).go();
      await _db.delete(_db.catalogItems).go();
      await _db.delete(_db.catalogCategories).go();
      await _db.delete(_db.operators).go();
      await _db.delete(_db.terminalConfigs).go();
      await _db.delete(_db.currencies).go();
      await _upsertTerminalConfig(config);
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

  Future<TerminalConfig?> ensureGuestSelfCheckoutReady() async {
    return _db.transaction(() async {
      await _upsertOperator(guestOperator);
      return _readTerminalConfig();
    });
  }

  Future<void> saveReseller(Operator reseller) async {
    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.operators,
      )..where((row) => row.id.equals(reseller.id))).getSingleOrNull();
      if (existing != null && existing.role != OperatorRole.reseller) {
        throw StateError('A store account already uses this reseller ID.');
      }
      await _upsertOperator(reseller);
    });
  }

  Future<TerminalConfig?> _readTerminalConfig() async {
    final row = await (_db.select(_db.terminalConfigs)..limit(1)).getSingleOrNull();
    return row == null ? null : terminalConfigFromRow(row);
  }

  Future<void> _assertCurrencyUnchanged(TerminalConfig config) async {
    final current = (await _readTerminalConfig())?.moneySettings.currency;
    final next = config.moneySettings.currency;
    if (current == null || current == next) {
      return;
    }
    final order = await (_db.select(_db.orders)..limit(1)).getSingleOrNull();
    if (order != null) {
      throw StoreCurrencyChangedException(from: current.code, to: next.code);
    }
  }

  Future<MasterDataCounts> readMasterDataCounts() async {
    final configCountExp = _db.terminalConfigs.terminalId.count();
    final opCountExp = _db.operators.id.count();
    final itemCountExp = _db.catalogItems.id.count();

    final configCount =
        await (_db.selectOnly(_db.terminalConfigs)
              ..addColumns(<Expression<Object>>[configCountExp]))
            .map((row) => row.read(configCountExp) ?? 0)
            .getSingle();
    final opCount =
        await (_db.selectOnly(_db.operators)
              ..addColumns(<Expression<Object>>[opCountExp])
              ..where(_db.operators.isActive.equals(true)))
            .map((row) => row.read(opCountExp) ?? 0)
            .getSingle();
    final itemCount =
        await (_db.selectOnly(_db.catalogItems)
              ..addColumns(<Expression<Object>>[itemCountExp])
              ..where(_db.catalogItems.isActive.equals(true)))
            .map((row) => row.read(itemCountExp) ?? 0)
            .getSingle();

    return MasterDataCounts(
      hasTerminalConfig: configCount > 0,
      operatorCount: opCount,
      catalogItemCount: itemCount,
    );
  }

  Future<void> _upsertTerminalConfig(TerminalConfig config) async {
    await _currencies.upsert(config.moneySettings.currency);
    await _db.into(_db.terminalConfigs).insertOnConflictUpdate(terminalConfigToCompanion(config));
  }

  Future<void> _upsertOperator(Operator op) async {
    await _db
        .into(_db.operators)
        .insertOnConflictUpdate(
          OperatorsCompanion.insert(
            id: op.id,
            displayName: op.displayName,
            shortName: op.shortName,
            role: op.role,
            pinHash: op.pinHash,
            isActive: Value<bool>(op.isActive),
          ),
        );
  }

  Future<void> _upsertCategory(CatalogItemCategory category) async {
    await _db
        .into(_db.catalogCategories)
        .insertOnConflictUpdate(
          CatalogCategoriesCompanion.insert(id: category.id, name: category.name),
        );
  }

  Future<void> _upsertCatalogItem(CatalogItem item) async {
    await _db
        .into(_db.catalogItems)
        .insertOnConflictUpdate(
          CatalogItemsCompanion.insert(
            id: item.id,
            sku: item.sku,
            name: item.name,
            categoryId: item.categoryId,
            categoryName: item.categoryName,
            currencyCode: item.unitPriceMinor.currency.code,
            unitPriceMinor: item.unitPriceMinor.minor,
            thumbnailUrl: Value<String?>(item.thumbnailUrl),
            isActive: Value<bool>(item.isActive),
          ),
        );
  }
}
