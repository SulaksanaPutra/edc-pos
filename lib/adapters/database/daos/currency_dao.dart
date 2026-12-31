import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/domain/value_objects/currency.dart';

class CurrencyDao {
  CurrencyDao(this._db);

  final PosDatabase _db;

  Future<void> upsert(Currency currency) async {
    await _db
        .into(_db.currencies)
        .insertOnConflictUpdate(
          CurrenciesCompanion.insert(
            code: currency.code,
            symbol: currency.symbol,
            decimalDigits: currency.decimalDigits,
            groupSeparator: currency.groupSeparator,
            decimalSeparator: currency.decimalSeparator,
          ),
        );
  }

  Future<Currency> byCode(String code) async {
    final row = await (_db.select(_db.currencies)..where((t) => t.code.equals(code))).getSingle();
    return _toCurrency(row);
  }

  Future<List<T>> mapRows<R, T>(
    List<R> rows,
    String Function(R row) codeOf,
    T Function(R row, Currency currency) toEntity,
  ) async {
    final codes = rows.map(codeOf).toSet();
    final currencyRows = await (_db.select(_db.currencies)..where((t) => t.code.isIn(codes))).get();
    final byCode = <String, Currency>{for (final row in currencyRows) row.code: _toCurrency(row)};
    return rows.map((row) => toEntity(row, byCode[codeOf(row)]!)).toList(growable: false);
  }

  Currency _toCurrency(CurrencyRow row) => Currency(
    code: row.code,
    symbol: row.symbol,
    decimalDigits: row.decimalDigits,
    groupSeparator: row.groupSeparator,
    decimalSeparator: row.decimalSeparator,
  );
}
