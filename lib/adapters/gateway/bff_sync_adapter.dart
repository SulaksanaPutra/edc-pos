import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

/// Syncs master data (`TerminalConfig`, `Operator`, `CatalogItem`) from the
/// Cloud BFF API into the local SQLite/SQLCipher cache (`INSERT OR REPLACE`).
///
/// Falls back silently to existing local SQLite data when offline or unreachable.
final class BffSyncAdapter {
  const BffSyncAdapter({required Dio dio, required AegisDatabase database})
    : _dio = dio,
      _db = database;

  final Dio _dio;
  final AegisDatabase _db;

  /// Pulls terminal config, active operators, and catalog items into SQLite.
  /// Returns `true` if all 3 endpoints succeeded.
  Future<bool> syncMasterData() async {
    try {
      final configRes = await _dio.get<Map<String, Object?>>('/v1/terminal/config');
      final configData = configRes.data;
      if (configData != null) {
        final config = TerminalConfig.fromJson(configData);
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

      final opsRes = await _dio.get<List<Object?>>('/v1/operators');
      final opsData = opsRes.data;
      if (opsData != null) {
        for (final raw in opsData) {
          if (raw is Map<String, Object?>) {
            final op = Operator.fromJson(raw);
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
        }
      }

      final catRes = await _dio.get<List<Object?>>('/v1/catalog/items');
      final catData = catRes.data;
      if (catData != null) {
        for (final raw in catData) {
          if (raw is Map<String, Object?>) {
            final normalized = Map<String, Object?>.from(raw)
              ..update('category', (v) => v is String ? v.toUpperCase() : v);
            final item = CatalogItem.fromJson(normalized);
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
      }
      return true;
    } on DioException {
      return false;
    } on FormatException {
      return false;
    }
  }
}
