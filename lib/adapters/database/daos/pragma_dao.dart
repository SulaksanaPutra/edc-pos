import 'package:aegistill_mpos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

@immutable
class PragmaSnapshot {
  const PragmaSnapshot({
    required this.journalMode,
    required this.synchronous,
    required this.foreignKeys,
    required this.busyTimeout,
  });

  final String journalMode;
  final int synchronous;
  final int foreignKeys;
  final int busyTimeout;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PragmaSnapshot &&
        other.journalMode == journalMode &&
        other.synchronous == synchronous &&
        other.foreignKeys == foreignKeys &&
        other.busyTimeout == busyTimeout;
  }

  @override
  int get hashCode => Object.hash(journalMode, synchronous, foreignKeys, busyTimeout);
}

/// Isolates all raw SQL / PRAGMA statements strictly inside
/// `lib/adapters/database/daos/` to satisfy DB-04.
class PragmaDao {
  PragmaDao(this._db);

  final DatabaseConnectionUser _db;

  /// Applies SQLCipher AES-256 keying and crash-safety durability PRAGMAs
  /// prior to executing migrations or schema checks.
  Future<void> applyHardeningPragmas({String? hexKey}) async {
    if (hexKey != null) {
      final validated = SqlCipherKeyStore.validateHexKey(hexKey);
      final keyLiteral = "x'$validated'";
      await _db.customStatement('PRAGMA key = $keyLiteral');
    }
    await _db.customStatement('PRAGMA cipher_compatibility = 4');
    await _db.customStatement('PRAGMA journal_mode = WAL');
    await _db.customStatement('PRAGMA synchronous = FULL');
    await _db.customStatement('PRAGMA foreign_keys = ON');
    await _db.customStatement('PRAGMA busy_timeout = 5000');
  }

  Future<PragmaSnapshot> readPragmaSnapshot() async {
    final journalRow = await _db.customSelect('PRAGMA journal_mode').getSingle();
    final syncRow = await _db.customSelect('PRAGMA synchronous').getSingle();
    final fkRow = await _db.customSelect('PRAGMA foreign_keys').getSingle();
    final timeoutRow = await _db.customSelect('PRAGMA busy_timeout').getSingle();

    return PragmaSnapshot(
      journalMode: journalRow.read<String>('journal_mode').toLowerCase(),
      synchronous: syncRow.read<int>('synchronous'),
      foreignKeys: fkRow.read<int>('foreign_keys'),
      busyTimeout: timeoutRow.read<int>('timeout'),
    );
  }

  Future<void> checkpointWalTruncate() async {
    await _db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
  }

  Future<void> createSchemaV1() async {
    for (final ddl in _schemaV1Statements) {
      await _db.customStatement(ddl);
    }
  }

  Future<List<String>> listUserTables() async {
    final rows = await _db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get();
    return rows.map((row) => row.read<String>('name')).toList();
  }

  Future<List<Map<String, Object?>>> listForeignKeys(String tableName) async {
    final rows = await _db.customSelect('PRAGMA foreign_key_list($tableName)').get();
    return rows.map((row) => Map<String, Object?>.of(row.data)).toList();
  }

  Future<void> executeStatement(String sql, [List<Object?> args = const <Object?>[]]) async {
    await _db.customStatement(sql, args);
  }

  Future<List<Map<String, Object?>>> selectRows(String sql) async {
    final rows = await _db.customSelect(sql).get();
    return rows.map((row) => Map<String, Object?>.of(row.data)).toList();
  }

  static const List<String> _schemaV1Statements = <String>[
    '''
    CREATE TABLE IF NOT EXISTS terminal_configs (
      terminal_id TEXT NOT NULL PRIMARY KEY,
      store_name TEXT NOT NULL,
      branch_code TEXT NOT NULL,
      register_label TEXT NOT NULL,
      default_float_minor INTEGER NOT NULL,
      inventory_tracking_enabled INTEGER NOT NULL DEFAULT 0
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS operators (
      id TEXT NOT NULL PRIMARY KEY,
      display_name TEXT NOT NULL,
      short_name TEXT NOT NULL,
      role TEXT NOT NULL,
      pin_hash TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS catalog_items (
      id TEXT NOT NULL PRIMARY KEY,
      sku TEXT NOT NULL,
      name TEXT NOT NULL,
      category TEXT NOT NULL,
      unit_price_minor INTEGER NOT NULL,
      stock_count INTEGER,
      is_active INTEGER NOT NULL DEFAULT 1
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS shift_sessions (
      id TEXT NOT NULL PRIMARY KEY,
      terminal_id TEXT NOT NULL REFERENCES terminal_configs(terminal_id) ON DELETE RESTRICT,
      batch_number INTEGER NOT NULL,
      batch_status TEXT NOT NULL,
      owner_operator_id TEXT NOT NULL REFERENCES operators(id) ON DELETE RESTRICT,
      active_operator_id TEXT NOT NULL REFERENCES operators(id) ON DELETE RESTRICT,
      opening_float_minor INTEGER NOT NULL,
      status TEXT NOT NULL,
      opened_at_server_ms INTEGER NOT NULL,
      opened_at_monotonic_ms INTEGER NOT NULL,
      closed_at_server_ms INTEGER
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS orders (
      id TEXT NOT NULL PRIMARY KEY,
      receipt_number TEXT NOT NULL,
      shift_id TEXT NOT NULL REFERENCES shift_sessions(id) ON DELETE RESTRICT,
      operator_id TEXT NOT NULL REFERENCES operators(id) ON DELETE RESTRICT,
      note TEXT,
      subtotal_minor INTEGER NOT NULL,
      discount_mode TEXT NOT NULL,
      discount_minor INTEGER NOT NULL,
      net_taxable_minor INTEGER NOT NULL,
      tax_minor INTEGER NOT NULL,
      cash_rounding_minor INTEGER NOT NULL,
      mdr_minor INTEGER NOT NULL,
      total_minor INTEGER NOT NULL,
      refundable_remaining_minor INTEGER NOT NULL,
      status TEXT NOT NULL,
      version INTEGER NOT NULL DEFAULT 1,
      created_at_server_ms INTEGER NOT NULL,
      updated_at_server_ms INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS order_line_items (
      id TEXT NOT NULL PRIMARY KEY,
      order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
      catalog_item_id TEXT REFERENCES catalog_items(id) ON DELETE SET NULL,
      sku TEXT NOT NULL,
      name TEXT NOT NULL,
      unit_price_minor INTEGER NOT NULL,
      quantity INTEGER NOT NULL,
      line_total_minor INTEGER NOT NULL,
      custom_note TEXT
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS payment_legs (
      id TEXT NOT NULL PRIMARY KEY,
      order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
      leg_index INTEGER NOT NULL,
      idempotency_key TEXT NOT NULL UNIQUE,
      tender_type TEXT NOT NULL,
      amount_minor INTEGER NOT NULL,
      cash_tendered_minor INTEGER,
      cash_change_minor INTEGER,
      fsm_state TEXT NOT NULL,
      fsm_rank INTEGER NOT NULL,
      server_event_seq INTEGER NOT NULL DEFAULT 0,
      edc_reference TEXT,
      approval_code TEXT,
      masked_pan TEXT,
      card_token_hash TEXT,
      gateway_intent_id TEXT,
      batch_id TEXT,
      print_count INTEGER NOT NULL DEFAULT 0,
      expires_at_monotonic_ms INTEGER,
      created_at_server_ms INTEGER NOT NULL,
      updated_at_server_ms INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS ledger_entries (
      id TEXT NOT NULL PRIMARY KEY,
      journal_batch_id TEXT NOT NULL,
      order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
      payment_leg_id TEXT NOT NULL REFERENCES payment_legs(id) ON DELETE RESTRICT,
      account_code TEXT NOT NULL,
      debit_minor INTEGER NOT NULL,
      credit_minor INTEGER NOT NULL,
      entry_type TEXT NOT NULL,
      entry_hash TEXT NOT NULL,
      created_at_server_ms INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS refund_records (
      id TEXT NOT NULL PRIMARY KEY,
      order_id TEXT NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
      payment_leg_id TEXT NOT NULL REFERENCES payment_legs(id) ON DELETE RESTRICT,
      idempotency_key TEXT NOT NULL UNIQUE,
      amount_minor INTEGER NOT NULL,
      reason_code TEXT NOT NULL,
      authorized_by_supervisor_id TEXT NOT NULL REFERENCES operators(id) ON DELETE RESTRICT,
      gateway_refund_ref TEXT NOT NULL,
      created_at_server_ms INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS offline_queue_items (
      id TEXT NOT NULL PRIMARY KEY,
      payment_leg_id TEXT NOT NULL REFERENCES payment_legs(id) ON DELETE CASCADE,
      payload_json TEXT NOT NULL,
      masked_card_hash TEXT,
      queued_at_monotonic_ms INTEGER NOT NULL,
      ttl_ms INTEGER NOT NULL,
      retry_count INTEGER NOT NULL DEFAULT 0,
      replay_status TEXT NOT NULL,
      last_error TEXT
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS exception_events (
      id TEXT NOT NULL PRIMARY KEY,
      type TEXT NOT NULL,
      order_id TEXT REFERENCES orders(id) ON DELETE SET NULL,
      payment_leg_id TEXT REFERENCES payment_legs(id) ON DELETE SET NULL,
      gateway_ref TEXT NOT NULL,
      amount_minor INTEGER NOT NULL,
      latency_delta_ms INTEGER,
      status TEXT NOT NULL,
      reason_code TEXT,
      resolved_by_supervisor_id TEXT,
      created_at_server_ms INTEGER NOT NULL,
      resolved_at_server_ms INTEGER
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS eod_reconciliations (
      id TEXT NOT NULL PRIMARY KEY,
      shift_id TEXT NOT NULL REFERENCES shift_sessions(id) ON DELETE RESTRICT,
      batch_number INTEGER NOT NULL,
      card_wal_total_minor INTEGER NOT NULL,
      card_edc_total_minor INTEGER NOT NULL,
      card_acquirer_total_minor INTEGER NOT NULL,
      card_variance_minor INTEGER NOT NULL,
      qris_wallet_wal_total_minor INTEGER NOT NULL,
      qris_wallet_acquirer_total_minor INTEGER NOT NULL,
      qris_wallet_variance_minor INTEGER NOT NULL,
      expected_cash_minor INTEGER NOT NULL,
      counted_cash_minor INTEGER NOT NULL,
      cash_variance_minor INTEGER NOT NULL,
      override_reason_code TEXT,
      approved_by_supervisor_id TEXT,
      audit_pack_hash TEXT NOT NULL,
      closed_at_server_ms INTEGER NOT NULL
    )
    ''',
  ];
}
