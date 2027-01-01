// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CurrenciesTable extends Currencies with TableInfo<$CurrenciesTable, CurrencyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CurrenciesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
    'symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decimalDigitsMeta = const VerificationMeta('decimalDigits');
  @override
  late final GeneratedColumn<int> decimalDigits = GeneratedColumn<int>(
    'decimal_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupSeparatorMeta = const VerificationMeta('groupSeparator');
  @override
  late final GeneratedColumn<String> groupSeparator = GeneratedColumn<String>(
    'group_separator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decimalSeparatorMeta = const VerificationMeta('decimalSeparator');
  @override
  late final GeneratedColumn<String> decimalSeparator = GeneratedColumn<String>(
    'decimal_separator',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    code,
    symbol,
    decimalDigits,
    groupSeparator,
    decimalSeparator,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'currencies';
  @override
  VerificationContext validateIntegrity(
    Insertable<CurrencyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(_codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('symbol')) {
      context.handle(_symbolMeta, symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta));
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('decimal_digits')) {
      context.handle(
        _decimalDigitsMeta,
        decimalDigits.isAcceptableOrUnknown(data['decimal_digits']!, _decimalDigitsMeta),
      );
    } else if (isInserting) {
      context.missing(_decimalDigitsMeta);
    }
    if (data.containsKey('group_separator')) {
      context.handle(
        _groupSeparatorMeta,
        groupSeparator.isAcceptableOrUnknown(data['group_separator']!, _groupSeparatorMeta),
      );
    } else if (isInserting) {
      context.missing(_groupSeparatorMeta);
    }
    if (data.containsKey('decimal_separator')) {
      context.handle(
        _decimalSeparatorMeta,
        decimalSeparator.isAcceptableOrUnknown(data['decimal_separator']!, _decimalSeparatorMeta),
      );
    } else if (isInserting) {
      context.missing(_decimalSeparatorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  CurrencyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CurrencyRow(
      code: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      symbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol'],
      )!,
      decimalDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}decimal_digits'],
      )!,
      groupSeparator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_separator'],
      )!,
      decimalSeparator: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decimal_separator'],
      )!,
    );
  }

  @override
  $CurrenciesTable createAlias(String alias) {
    return $CurrenciesTable(attachedDatabase, alias);
  }
}

class CurrencyRow extends DataClass implements Insertable<CurrencyRow> {
  final String code;
  final String symbol;
  final int decimalDigits;
  final String groupSeparator;
  final String decimalSeparator;
  const CurrencyRow({
    required this.code,
    required this.symbol,
    required this.decimalDigits,
    required this.groupSeparator,
    required this.decimalSeparator,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['symbol'] = Variable<String>(symbol);
    map['decimal_digits'] = Variable<int>(decimalDigits);
    map['group_separator'] = Variable<String>(groupSeparator);
    map['decimal_separator'] = Variable<String>(decimalSeparator);
    return map;
  }

  CurrenciesCompanion toCompanion(bool nullToAbsent) {
    return CurrenciesCompanion(
      code: Value(code),
      symbol: Value(symbol),
      decimalDigits: Value(decimalDigits),
      groupSeparator: Value(groupSeparator),
      decimalSeparator: Value(decimalSeparator),
    );
  }

  factory CurrencyRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CurrencyRow(
      code: serializer.fromJson<String>(json['code']),
      symbol: serializer.fromJson<String>(json['symbol']),
      decimalDigits: serializer.fromJson<int>(json['decimalDigits']),
      groupSeparator: serializer.fromJson<String>(json['groupSeparator']),
      decimalSeparator: serializer.fromJson<String>(json['decimalSeparator']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'symbol': serializer.toJson<String>(symbol),
      'decimalDigits': serializer.toJson<int>(decimalDigits),
      'groupSeparator': serializer.toJson<String>(groupSeparator),
      'decimalSeparator': serializer.toJson<String>(decimalSeparator),
    };
  }

  CurrencyRow copyWith({
    String? code,
    String? symbol,
    int? decimalDigits,
    String? groupSeparator,
    String? decimalSeparator,
  }) => CurrencyRow(
    code: code ?? this.code,
    symbol: symbol ?? this.symbol,
    decimalDigits: decimalDigits ?? this.decimalDigits,
    groupSeparator: groupSeparator ?? this.groupSeparator,
    decimalSeparator: decimalSeparator ?? this.decimalSeparator,
  );
  CurrencyRow copyWithCompanion(CurrenciesCompanion data) {
    return CurrencyRow(
      code: data.code.present ? data.code.value : this.code,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      decimalDigits: data.decimalDigits.present ? data.decimalDigits.value : this.decimalDigits,
      groupSeparator: data.groupSeparator.present ? data.groupSeparator.value : this.groupSeparator,
      decimalSeparator: data.decimalSeparator.present
          ? data.decimalSeparator.value
          : this.decimalSeparator,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CurrencyRow(')
          ..write('code: $code, ')
          ..write('symbol: $symbol, ')
          ..write('decimalDigits: $decimalDigits, ')
          ..write('groupSeparator: $groupSeparator, ')
          ..write('decimalSeparator: $decimalSeparator')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(code, symbol, decimalDigits, groupSeparator, decimalSeparator);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CurrencyRow &&
          other.code == this.code &&
          other.symbol == this.symbol &&
          other.decimalDigits == this.decimalDigits &&
          other.groupSeparator == this.groupSeparator &&
          other.decimalSeparator == this.decimalSeparator);
}

class CurrenciesCompanion extends UpdateCompanion<CurrencyRow> {
  final Value<String> code;
  final Value<String> symbol;
  final Value<int> decimalDigits;
  final Value<String> groupSeparator;
  final Value<String> decimalSeparator;
  final Value<int> rowid;
  const CurrenciesCompanion({
    this.code = const Value.absent(),
    this.symbol = const Value.absent(),
    this.decimalDigits = const Value.absent(),
    this.groupSeparator = const Value.absent(),
    this.decimalSeparator = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CurrenciesCompanion.insert({
    required String code,
    required String symbol,
    required int decimalDigits,
    required String groupSeparator,
    required String decimalSeparator,
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       symbol = Value(symbol),
       decimalDigits = Value(decimalDigits),
       groupSeparator = Value(groupSeparator),
       decimalSeparator = Value(decimalSeparator);
  static Insertable<CurrencyRow> custom({
    Expression<String>? code,
    Expression<String>? symbol,
    Expression<int>? decimalDigits,
    Expression<String>? groupSeparator,
    Expression<String>? decimalSeparator,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (symbol != null) 'symbol': symbol,
      if (decimalDigits != null) 'decimal_digits': decimalDigits,
      if (groupSeparator != null) 'group_separator': groupSeparator,
      if (decimalSeparator != null) 'decimal_separator': decimalSeparator,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CurrenciesCompanion copyWith({
    Value<String>? code,
    Value<String>? symbol,
    Value<int>? decimalDigits,
    Value<String>? groupSeparator,
    Value<String>? decimalSeparator,
    Value<int>? rowid,
  }) {
    return CurrenciesCompanion(
      code: code ?? this.code,
      symbol: symbol ?? this.symbol,
      decimalDigits: decimalDigits ?? this.decimalDigits,
      groupSeparator: groupSeparator ?? this.groupSeparator,
      decimalSeparator: decimalSeparator ?? this.decimalSeparator,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (decimalDigits.present) {
      map['decimal_digits'] = Variable<int>(decimalDigits.value);
    }
    if (groupSeparator.present) {
      map['group_separator'] = Variable<String>(groupSeparator.value);
    }
    if (decimalSeparator.present) {
      map['decimal_separator'] = Variable<String>(decimalSeparator.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CurrenciesCompanion(')
          ..write('code: $code, ')
          ..write('symbol: $symbol, ')
          ..write('decimalDigits: $decimalDigits, ')
          ..write('groupSeparator: $groupSeparator, ')
          ..write('decimalSeparator: $decimalSeparator, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TerminalConfigsTable extends TerminalConfigs
    with TableInfo<$TerminalConfigsTable, TerminalConfigRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TerminalConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _terminalIdMeta = const VerificationMeta('terminalId');
  @override
  late final GeneratedColumn<String> terminalId = GeneratedColumn<String>(
    'terminal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storeNameMeta = const VerificationMeta('storeName');
  @override
  late final GeneratedColumn<String> storeName = GeneratedColumn<String>(
    'store_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _branchCodeMeta = const VerificationMeta('branchCode');
  @override
  late final GeneratedColumn<String> branchCode = GeneratedColumn<String>(
    'branch_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _registerLabelMeta = const VerificationMeta('registerLabel');
  @override
  late final GeneratedColumn<String> registerLabel = GeneratedColumn<String>(
    'register_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _moneySettingsJsonMeta = const VerificationMeta(
    'moneySettingsJson',
  );
  @override
  late final GeneratedColumn<String> moneySettingsJson = GeneratedColumn<String>(
    'money_settings_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookingHoursJsonMeta = const VerificationMeta('bookingHoursJson');
  @override
  late final GeneratedColumn<String> bookingHoursJson = GeneratedColumn<String>(
    'booking_hours_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defaultFloatMinorMeta = const VerificationMeta(
    'defaultFloatMinor',
  );
  @override
  late final GeneratedColumn<int> defaultFloatMinor = GeneratedColumn<int>(
    'default_float_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inventoryTrackingEnabledMeta = const VerificationMeta(
    'inventoryTrackingEnabled',
  );
  @override
  late final GeneratedColumn<bool> inventoryTrackingEnabled = GeneratedColumn<bool>(
    'inventory_tracking_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("inventory_tracking_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant<bool>(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    terminalId,
    storeName,
    branchCode,
    registerLabel,
    currencyCode,
    moneySettingsJson,
    bookingHoursJson,
    defaultFloatMinor,
    inventoryTrackingEnabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'terminal_configs';
  @override
  VerificationContext validateIntegrity(
    Insertable<TerminalConfigRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('terminal_id')) {
      context.handle(
        _terminalIdMeta,
        terminalId.isAcceptableOrUnknown(data['terminal_id']!, _terminalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_terminalIdMeta);
    }
    if (data.containsKey('store_name')) {
      context.handle(
        _storeNameMeta,
        storeName.isAcceptableOrUnknown(data['store_name']!, _storeNameMeta),
      );
    } else if (isInserting) {
      context.missing(_storeNameMeta);
    }
    if (data.containsKey('branch_code')) {
      context.handle(
        _branchCodeMeta,
        branchCode.isAcceptableOrUnknown(data['branch_code']!, _branchCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_branchCodeMeta);
    }
    if (data.containsKey('register_label')) {
      context.handle(
        _registerLabelMeta,
        registerLabel.isAcceptableOrUnknown(data['register_label']!, _registerLabelMeta),
      );
    } else if (isInserting) {
      context.missing(_registerLabelMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('money_settings_json')) {
      context.handle(
        _moneySettingsJsonMeta,
        moneySettingsJson.isAcceptableOrUnknown(
          data['money_settings_json']!,
          _moneySettingsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moneySettingsJsonMeta);
    }
    if (data.containsKey('booking_hours_json')) {
      context.handle(
        _bookingHoursJsonMeta,
        bookingHoursJson.isAcceptableOrUnknown(data['booking_hours_json']!, _bookingHoursJsonMeta),
      );
    }
    if (data.containsKey('default_float_minor')) {
      context.handle(
        _defaultFloatMinorMeta,
        defaultFloatMinor.isAcceptableOrUnknown(
          data['default_float_minor']!,
          _defaultFloatMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultFloatMinorMeta);
    }
    if (data.containsKey('inventory_tracking_enabled')) {
      context.handle(
        _inventoryTrackingEnabledMeta,
        inventoryTrackingEnabled.isAcceptableOrUnknown(
          data['inventory_tracking_enabled']!,
          _inventoryTrackingEnabledMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {terminalId};
  @override
  TerminalConfigRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TerminalConfigRow(
      terminalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}terminal_id'],
      )!,
      storeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}store_name'],
      )!,
      branchCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}branch_code'],
      )!,
      registerLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}register_label'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      moneySettingsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}money_settings_json'],
      )!,
      bookingHoursJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}booking_hours_json'],
      ),
      defaultFloatMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}default_float_minor'],
      )!,
      inventoryTrackingEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}inventory_tracking_enabled'],
      )!,
    );
  }

  @override
  $TerminalConfigsTable createAlias(String alias) {
    return $TerminalConfigsTable(attachedDatabase, alias);
  }
}

class TerminalConfigRow extends DataClass implements Insertable<TerminalConfigRow> {
  final String terminalId;
  final String storeName;
  final String branchCode;
  final String registerLabel;
  final String currencyCode;
  final String moneySettingsJson;
  final String? bookingHoursJson;
  final int defaultFloatMinor;
  final bool inventoryTrackingEnabled;
  const TerminalConfigRow({
    required this.terminalId,
    required this.storeName,
    required this.branchCode,
    required this.registerLabel,
    required this.currencyCode,
    required this.moneySettingsJson,
    this.bookingHoursJson,
    required this.defaultFloatMinor,
    required this.inventoryTrackingEnabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['terminal_id'] = Variable<String>(terminalId);
    map['store_name'] = Variable<String>(storeName);
    map['branch_code'] = Variable<String>(branchCode);
    map['register_label'] = Variable<String>(registerLabel);
    map['currency_code'] = Variable<String>(currencyCode);
    map['money_settings_json'] = Variable<String>(moneySettingsJson);
    if (!nullToAbsent || bookingHoursJson != null) {
      map['booking_hours_json'] = Variable<String>(bookingHoursJson);
    }
    map['default_float_minor'] = Variable<int>(defaultFloatMinor);
    map['inventory_tracking_enabled'] = Variable<bool>(inventoryTrackingEnabled);
    return map;
  }

  TerminalConfigsCompanion toCompanion(bool nullToAbsent) {
    return TerminalConfigsCompanion(
      terminalId: Value(terminalId),
      storeName: Value(storeName),
      branchCode: Value(branchCode),
      registerLabel: Value(registerLabel),
      currencyCode: Value(currencyCode),
      moneySettingsJson: Value(moneySettingsJson),
      bookingHoursJson: bookingHoursJson == null && nullToAbsent
          ? const Value.absent()
          : Value(bookingHoursJson),
      defaultFloatMinor: Value(defaultFloatMinor),
      inventoryTrackingEnabled: Value(inventoryTrackingEnabled),
    );
  }

  factory TerminalConfigRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TerminalConfigRow(
      terminalId: serializer.fromJson<String>(json['terminalId']),
      storeName: serializer.fromJson<String>(json['storeName']),
      branchCode: serializer.fromJson<String>(json['branchCode']),
      registerLabel: serializer.fromJson<String>(json['registerLabel']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      moneySettingsJson: serializer.fromJson<String>(json['moneySettingsJson']),
      bookingHoursJson: serializer.fromJson<String?>(json['bookingHoursJson']),
      defaultFloatMinor: serializer.fromJson<int>(json['defaultFloatMinor']),
      inventoryTrackingEnabled: serializer.fromJson<bool>(json['inventoryTrackingEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'terminalId': serializer.toJson<String>(terminalId),
      'storeName': serializer.toJson<String>(storeName),
      'branchCode': serializer.toJson<String>(branchCode),
      'registerLabel': serializer.toJson<String>(registerLabel),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'moneySettingsJson': serializer.toJson<String>(moneySettingsJson),
      'bookingHoursJson': serializer.toJson<String?>(bookingHoursJson),
      'defaultFloatMinor': serializer.toJson<int>(defaultFloatMinor),
      'inventoryTrackingEnabled': serializer.toJson<bool>(inventoryTrackingEnabled),
    };
  }

  TerminalConfigRow copyWith({
    String? terminalId,
    String? storeName,
    String? branchCode,
    String? registerLabel,
    String? currencyCode,
    String? moneySettingsJson,
    Value<String?> bookingHoursJson = const Value.absent(),
    int? defaultFloatMinor,
    bool? inventoryTrackingEnabled,
  }) => TerminalConfigRow(
    terminalId: terminalId ?? this.terminalId,
    storeName: storeName ?? this.storeName,
    branchCode: branchCode ?? this.branchCode,
    registerLabel: registerLabel ?? this.registerLabel,
    currencyCode: currencyCode ?? this.currencyCode,
    moneySettingsJson: moneySettingsJson ?? this.moneySettingsJson,
    bookingHoursJson: bookingHoursJson.present ? bookingHoursJson.value : this.bookingHoursJson,
    defaultFloatMinor: defaultFloatMinor ?? this.defaultFloatMinor,
    inventoryTrackingEnabled: inventoryTrackingEnabled ?? this.inventoryTrackingEnabled,
  );
  TerminalConfigRow copyWithCompanion(TerminalConfigsCompanion data) {
    return TerminalConfigRow(
      terminalId: data.terminalId.present ? data.terminalId.value : this.terminalId,
      storeName: data.storeName.present ? data.storeName.value : this.storeName,
      branchCode: data.branchCode.present ? data.branchCode.value : this.branchCode,
      registerLabel: data.registerLabel.present ? data.registerLabel.value : this.registerLabel,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      moneySettingsJson: data.moneySettingsJson.present
          ? data.moneySettingsJson.value
          : this.moneySettingsJson,
      bookingHoursJson: data.bookingHoursJson.present
          ? data.bookingHoursJson.value
          : this.bookingHoursJson,
      defaultFloatMinor: data.defaultFloatMinor.present
          ? data.defaultFloatMinor.value
          : this.defaultFloatMinor,
      inventoryTrackingEnabled: data.inventoryTrackingEnabled.present
          ? data.inventoryTrackingEnabled.value
          : this.inventoryTrackingEnabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TerminalConfigRow(')
          ..write('terminalId: $terminalId, ')
          ..write('storeName: $storeName, ')
          ..write('branchCode: $branchCode, ')
          ..write('registerLabel: $registerLabel, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('moneySettingsJson: $moneySettingsJson, ')
          ..write('bookingHoursJson: $bookingHoursJson, ')
          ..write('defaultFloatMinor: $defaultFloatMinor, ')
          ..write('inventoryTrackingEnabled: $inventoryTrackingEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    terminalId,
    storeName,
    branchCode,
    registerLabel,
    currencyCode,
    moneySettingsJson,
    bookingHoursJson,
    defaultFloatMinor,
    inventoryTrackingEnabled,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TerminalConfigRow &&
          other.terminalId == this.terminalId &&
          other.storeName == this.storeName &&
          other.branchCode == this.branchCode &&
          other.registerLabel == this.registerLabel &&
          other.currencyCode == this.currencyCode &&
          other.moneySettingsJson == this.moneySettingsJson &&
          other.bookingHoursJson == this.bookingHoursJson &&
          other.defaultFloatMinor == this.defaultFloatMinor &&
          other.inventoryTrackingEnabled == this.inventoryTrackingEnabled);
}

class TerminalConfigsCompanion extends UpdateCompanion<TerminalConfigRow> {
  final Value<String> terminalId;
  final Value<String> storeName;
  final Value<String> branchCode;
  final Value<String> registerLabel;
  final Value<String> currencyCode;
  final Value<String> moneySettingsJson;
  final Value<String?> bookingHoursJson;
  final Value<int> defaultFloatMinor;
  final Value<bool> inventoryTrackingEnabled;
  final Value<int> rowid;
  const TerminalConfigsCompanion({
    this.terminalId = const Value.absent(),
    this.storeName = const Value.absent(),
    this.branchCode = const Value.absent(),
    this.registerLabel = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.moneySettingsJson = const Value.absent(),
    this.bookingHoursJson = const Value.absent(),
    this.defaultFloatMinor = const Value.absent(),
    this.inventoryTrackingEnabled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TerminalConfigsCompanion.insert({
    required String terminalId,
    required String storeName,
    required String branchCode,
    required String registerLabel,
    required String currencyCode,
    required String moneySettingsJson,
    this.bookingHoursJson = const Value.absent(),
    required int defaultFloatMinor,
    this.inventoryTrackingEnabled = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : terminalId = Value(terminalId),
       storeName = Value(storeName),
       branchCode = Value(branchCode),
       registerLabel = Value(registerLabel),
       currencyCode = Value(currencyCode),
       moneySettingsJson = Value(moneySettingsJson),
       defaultFloatMinor = Value(defaultFloatMinor);
  static Insertable<TerminalConfigRow> custom({
    Expression<String>? terminalId,
    Expression<String>? storeName,
    Expression<String>? branchCode,
    Expression<String>? registerLabel,
    Expression<String>? currencyCode,
    Expression<String>? moneySettingsJson,
    Expression<String>? bookingHoursJson,
    Expression<int>? defaultFloatMinor,
    Expression<bool>? inventoryTrackingEnabled,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (terminalId != null) 'terminal_id': terminalId,
      if (storeName != null) 'store_name': storeName,
      if (branchCode != null) 'branch_code': branchCode,
      if (registerLabel != null) 'register_label': registerLabel,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (moneySettingsJson != null) 'money_settings_json': moneySettingsJson,
      if (bookingHoursJson != null) 'booking_hours_json': bookingHoursJson,
      if (defaultFloatMinor != null) 'default_float_minor': defaultFloatMinor,
      if (inventoryTrackingEnabled != null) 'inventory_tracking_enabled': inventoryTrackingEnabled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TerminalConfigsCompanion copyWith({
    Value<String>? terminalId,
    Value<String>? storeName,
    Value<String>? branchCode,
    Value<String>? registerLabel,
    Value<String>? currencyCode,
    Value<String>? moneySettingsJson,
    Value<String?>? bookingHoursJson,
    Value<int>? defaultFloatMinor,
    Value<bool>? inventoryTrackingEnabled,
    Value<int>? rowid,
  }) {
    return TerminalConfigsCompanion(
      terminalId: terminalId ?? this.terminalId,
      storeName: storeName ?? this.storeName,
      branchCode: branchCode ?? this.branchCode,
      registerLabel: registerLabel ?? this.registerLabel,
      currencyCode: currencyCode ?? this.currencyCode,
      moneySettingsJson: moneySettingsJson ?? this.moneySettingsJson,
      bookingHoursJson: bookingHoursJson ?? this.bookingHoursJson,
      defaultFloatMinor: defaultFloatMinor ?? this.defaultFloatMinor,
      inventoryTrackingEnabled: inventoryTrackingEnabled ?? this.inventoryTrackingEnabled,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (terminalId.present) {
      map['terminal_id'] = Variable<String>(terminalId.value);
    }
    if (storeName.present) {
      map['store_name'] = Variable<String>(storeName.value);
    }
    if (branchCode.present) {
      map['branch_code'] = Variable<String>(branchCode.value);
    }
    if (registerLabel.present) {
      map['register_label'] = Variable<String>(registerLabel.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (moneySettingsJson.present) {
      map['money_settings_json'] = Variable<String>(moneySettingsJson.value);
    }
    if (bookingHoursJson.present) {
      map['booking_hours_json'] = Variable<String>(bookingHoursJson.value);
    }
    if (defaultFloatMinor.present) {
      map['default_float_minor'] = Variable<int>(defaultFloatMinor.value);
    }
    if (inventoryTrackingEnabled.present) {
      map['inventory_tracking_enabled'] = Variable<bool>(inventoryTrackingEnabled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TerminalConfigsCompanion(')
          ..write('terminalId: $terminalId, ')
          ..write('storeName: $storeName, ')
          ..write('branchCode: $branchCode, ')
          ..write('registerLabel: $registerLabel, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('moneySettingsJson: $moneySettingsJson, ')
          ..write('bookingHoursJson: $bookingHoursJson, ')
          ..write('defaultFloatMinor: $defaultFloatMinor, ')
          ..write('inventoryTrackingEnabled: $inventoryTrackingEnabled, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OperatorsTable extends Operators with TableInfo<$OperatorsTable, OperatorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OperatorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta('displayName');
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shortNameMeta = const VerificationMeta('shortName');
  @override
  late final GeneratedColumn<String> shortName = GeneratedColumn<String>(
    'short_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OperatorRole, String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<OperatorRole>($OperatorsTable.$converterrole);
  static const VerificationMeta _pinHashMeta = const VerificationMeta('pinHash');
  @override
  late final GeneratedColumn<String> pinHash = GeneratedColumn<String>(
    'pin_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
    defaultValue: const Constant<bool>(true),
  );
  @override
  List<GeneratedColumn> get $columns => [id, displayName, shortName, role, pinHash, isActive];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'operators';
  @override
  VerificationContext validateIntegrity(
    Insertable<OperatorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(data['display_name']!, _displayNameMeta),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('short_name')) {
      context.handle(
        _shortNameMeta,
        shortName.isAcceptableOrUnknown(data['short_name']!, _shortNameMeta),
      );
    } else if (isInserting) {
      context.missing(_shortNameMeta);
    }
    if (data.containsKey('pin_hash')) {
      context.handle(_pinHashMeta, pinHash.isAcceptableOrUnknown(data['pin_hash']!, _pinHashMeta));
    } else if (isInserting) {
      context.missing(_pinHashMeta);
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OperatorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OperatorRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      shortName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}short_name'],
      )!,
      role: $OperatorsTable.$converterrole.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      ),
      pinHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pin_hash'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $OperatorsTable createAlias(String alias) {
    return $OperatorsTable(attachedDatabase, alias);
  }

  static TypeConverter<OperatorRole, String> $converterrole = operatorRoleConverter;
}

class OperatorRow extends DataClass implements Insertable<OperatorRow> {
  final String id;
  final String displayName;
  final String shortName;
  final OperatorRole role;
  final String pinHash;
  final bool isActive;
  const OperatorRow({
    required this.id,
    required this.displayName,
    required this.shortName,
    required this.role,
    required this.pinHash,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['short_name'] = Variable<String>(shortName);
    {
      map['role'] = Variable<String>($OperatorsTable.$converterrole.toSql(role));
    }
    map['pin_hash'] = Variable<String>(pinHash);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  OperatorsCompanion toCompanion(bool nullToAbsent) {
    return OperatorsCompanion(
      id: Value(id),
      displayName: Value(displayName),
      shortName: Value(shortName),
      role: Value(role),
      pinHash: Value(pinHash),
      isActive: Value(isActive),
    );
  }

  factory OperatorRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OperatorRow(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      shortName: serializer.fromJson<String>(json['shortName']),
      role: serializer.fromJson<OperatorRole>(json['role']),
      pinHash: serializer.fromJson<String>(json['pinHash']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'shortName': serializer.toJson<String>(shortName),
      'role': serializer.toJson<OperatorRole>(role),
      'pinHash': serializer.toJson<String>(pinHash),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  OperatorRow copyWith({
    String? id,
    String? displayName,
    String? shortName,
    OperatorRole? role,
    String? pinHash,
    bool? isActive,
  }) => OperatorRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    shortName: shortName ?? this.shortName,
    role: role ?? this.role,
    pinHash: pinHash ?? this.pinHash,
    isActive: isActive ?? this.isActive,
  );
  OperatorRow copyWithCompanion(OperatorsCompanion data) {
    return OperatorRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present ? data.displayName.value : this.displayName,
      shortName: data.shortName.present ? data.shortName.value : this.shortName,
      role: data.role.present ? data.role.value : this.role,
      pinHash: data.pinHash.present ? data.pinHash.value : this.pinHash,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OperatorRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('shortName: $shortName, ')
          ..write('role: $role, ')
          ..write('pinHash: $pinHash, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, displayName, shortName, role, pinHash, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OperatorRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.shortName == this.shortName &&
          other.role == this.role &&
          other.pinHash == this.pinHash &&
          other.isActive == this.isActive);
}

class OperatorsCompanion extends UpdateCompanion<OperatorRow> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> shortName;
  final Value<OperatorRole> role;
  final Value<String> pinHash;
  final Value<bool> isActive;
  final Value<int> rowid;
  const OperatorsCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.shortName = const Value.absent(),
    this.role = const Value.absent(),
    this.pinHash = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OperatorsCompanion.insert({
    required String id,
    required String displayName,
    required String shortName,
    required OperatorRole role,
    required String pinHash,
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       shortName = Value(shortName),
       role = Value(role),
       pinHash = Value(pinHash);
  static Insertable<OperatorRow> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? shortName,
    Expression<String>? role,
    Expression<String>? pinHash,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (shortName != null) 'short_name': shortName,
      if (role != null) 'role': role,
      if (pinHash != null) 'pin_hash': pinHash,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OperatorsCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? shortName,
    Value<OperatorRole>? role,
    Value<String>? pinHash,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return OperatorsCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      shortName: shortName ?? this.shortName,
      role: role ?? this.role,
      pinHash: pinHash ?? this.pinHash,
      isActive: isActive ?? this.isActive,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (shortName.present) {
      map['short_name'] = Variable<String>(shortName.value);
    }
    if (role.present) {
      map['role'] = Variable<String>($OperatorsTable.$converterrole.toSql(role.value));
    }
    if (pinHash.present) {
      map['pin_hash'] = Variable<String>(pinHash.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OperatorsCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('shortName: $shortName, ')
          ..write('role: $role, ')
          ..write('pinHash: $pinHash, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogCategoriesTable extends CatalogCategories
    with TableInfo<$CatalogCategoriesTable, CatalogCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogCategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogCategoryRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
    );
  }

  @override
  $CatalogCategoriesTable createAlias(String alias) {
    return $CatalogCategoriesTable(attachedDatabase, alias);
  }
}

class CatalogCategoryRow extends DataClass implements Insertable<CatalogCategoryRow> {
  final String id;
  final String name;
  const CatalogCategoryRow({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  CatalogCategoriesCompanion toCompanion(bool nullToAbsent) {
    return CatalogCategoriesCompanion(id: Value(id), name: Value(name));
  }

  factory CatalogCategoryRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogCategoryRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  CatalogCategoryRow copyWith({String? id, String? name}) =>
      CatalogCategoryRow(id: id ?? this.id, name: name ?? this.name);
  CatalogCategoryRow copyWithCompanion(CatalogCategoriesCompanion data) {
    return CatalogCategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogCategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogCategoryRow && other.id == this.id && other.name == this.name);
}

class CatalogCategoriesCompanion extends UpdateCompanion<CatalogCategoryRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> rowid;
  const CatalogCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogCategoriesCompanion.insert({
    required String id,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<CatalogCategoryRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogCategoriesCompanion copyWith({Value<String>? id, Value<String>? name, Value<int>? rowid}) {
    return CatalogCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CatalogItemsTable extends CatalogItems with TableInfo<$CatalogItemsTable, CatalogItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta('categoryId');
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryNameMeta = const VerificationMeta('categoryName');
  @override
  late final GeneratedColumn<String> categoryName = GeneratedColumn<String>(
    'category_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _unitPriceMinorMeta = const VerificationMeta('unitPriceMinor');
  @override
  late final GeneratedColumn<int> unitPriceMinor = GeneratedColumn<int>(
    'unit_price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thumbnailUrlMeta = const VerificationMeta('thumbnailUrl');
  @override
  late final GeneratedColumn<String> thumbnailUrl = GeneratedColumn<String>(
    'thumbnail_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("is_active" IN (0, 1))'),
    defaultValue: const Constant<bool>(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sku,
    name,
    categoryId,
    categoryName,
    currencyCode,
    unitPriceMinor,
    thumbnailUrl,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sku')) {
      context.handle(_skuMeta, sku.isAcceptableOrUnknown(data['sku']!, _skuMeta));
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('category_name')) {
      context.handle(
        _categoryNameMeta,
        categoryName.isAcceptableOrUnknown(data['category_name']!, _categoryNameMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryNameMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('unit_price_minor')) {
      context.handle(
        _unitPriceMinorMeta,
        unitPriceMinor.isAcceptableOrUnknown(data['unit_price_minor']!, _unitPriceMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_unitPriceMinorMeta);
    }
    if (data.containsKey('thumbnail_url')) {
      context.handle(
        _thumbnailUrlMeta,
        thumbnailUrl.isAcceptableOrUnknown(data['thumbnail_url']!, _thumbnailUrlMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogItemRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      sku: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sku'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      categoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_name'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      unitPriceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_price_minor'],
      )!,
      thumbnailUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_url'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $CatalogItemsTable createAlias(String alias) {
    return $CatalogItemsTable(attachedDatabase, alias);
  }
}

class CatalogItemRow extends DataClass implements Insertable<CatalogItemRow> {
  final String id;
  final String sku;
  final String name;
  final String categoryId;
  final String categoryName;
  final String currencyCode;
  final int unitPriceMinor;
  final String? thumbnailUrl;
  final bool isActive;
  const CatalogItemRow({
    required this.id,
    required this.sku,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.currencyCode,
    required this.unitPriceMinor,
    this.thumbnailUrl,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sku'] = Variable<String>(sku);
    map['name'] = Variable<String>(name);
    map['category_id'] = Variable<String>(categoryId);
    map['category_name'] = Variable<String>(categoryName);
    map['currency_code'] = Variable<String>(currencyCode);
    map['unit_price_minor'] = Variable<int>(unitPriceMinor);
    if (!nullToAbsent || thumbnailUrl != null) {
      map['thumbnail_url'] = Variable<String>(thumbnailUrl);
    }
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  CatalogItemsCompanion toCompanion(bool nullToAbsent) {
    return CatalogItemsCompanion(
      id: Value(id),
      sku: Value(sku),
      name: Value(name),
      categoryId: Value(categoryId),
      categoryName: Value(categoryName),
      currencyCode: Value(currencyCode),
      unitPriceMinor: Value(unitPriceMinor),
      thumbnailUrl: thumbnailUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailUrl),
      isActive: Value(isActive),
    );
  }

  factory CatalogItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogItemRow(
      id: serializer.fromJson<String>(json['id']),
      sku: serializer.fromJson<String>(json['sku']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      categoryName: serializer.fromJson<String>(json['categoryName']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      unitPriceMinor: serializer.fromJson<int>(json['unitPriceMinor']),
      thumbnailUrl: serializer.fromJson<String?>(json['thumbnailUrl']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sku': serializer.toJson<String>(sku),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<String>(categoryId),
      'categoryName': serializer.toJson<String>(categoryName),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'unitPriceMinor': serializer.toJson<int>(unitPriceMinor),
      'thumbnailUrl': serializer.toJson<String?>(thumbnailUrl),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  CatalogItemRow copyWith({
    String? id,
    String? sku,
    String? name,
    String? categoryId,
    String? categoryName,
    String? currencyCode,
    int? unitPriceMinor,
    Value<String?> thumbnailUrl = const Value.absent(),
    bool? isActive,
  }) => CatalogItemRow(
    id: id ?? this.id,
    sku: sku ?? this.sku,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    categoryName: categoryName ?? this.categoryName,
    currencyCode: currencyCode ?? this.currencyCode,
    unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
    thumbnailUrl: thumbnailUrl.present ? thumbnailUrl.value : this.thumbnailUrl,
    isActive: isActive ?? this.isActive,
  );
  CatalogItemRow copyWithCompanion(CatalogItemsCompanion data) {
    return CatalogItemRow(
      id: data.id.present ? data.id.value : this.id,
      sku: data.sku.present ? data.sku.value : this.sku,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present ? data.categoryId.value : this.categoryId,
      categoryName: data.categoryName.present ? data.categoryName.value : this.categoryName,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      unitPriceMinor: data.unitPriceMinor.present ? data.unitPriceMinor.value : this.unitPriceMinor,
      thumbnailUrl: data.thumbnailUrl.present ? data.thumbnailUrl.value : this.thumbnailUrl,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogItemRow(')
          ..write('id: $id, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryName: $categoryName, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('thumbnailUrl: $thumbnailUrl, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sku,
    name,
    categoryId,
    categoryName,
    currencyCode,
    unitPriceMinor,
    thumbnailUrl,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogItemRow &&
          other.id == this.id &&
          other.sku == this.sku &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.categoryName == this.categoryName &&
          other.currencyCode == this.currencyCode &&
          other.unitPriceMinor == this.unitPriceMinor &&
          other.thumbnailUrl == this.thumbnailUrl &&
          other.isActive == this.isActive);
}

class CatalogItemsCompanion extends UpdateCompanion<CatalogItemRow> {
  final Value<String> id;
  final Value<String> sku;
  final Value<String> name;
  final Value<String> categoryId;
  final Value<String> categoryName;
  final Value<String> currencyCode;
  final Value<int> unitPriceMinor;
  final Value<String?> thumbnailUrl;
  final Value<bool> isActive;
  final Value<int> rowid;
  const CatalogItemsCompanion({
    this.id = const Value.absent(),
    this.sku = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.categoryName = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.unitPriceMinor = const Value.absent(),
    this.thumbnailUrl = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CatalogItemsCompanion.insert({
    required String id,
    required String sku,
    required String name,
    required String categoryId,
    required String categoryName,
    required String currencyCode,
    required int unitPriceMinor,
    this.thumbnailUrl = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sku = Value(sku),
       name = Value(name),
       categoryId = Value(categoryId),
       categoryName = Value(categoryName),
       currencyCode = Value(currencyCode),
       unitPriceMinor = Value(unitPriceMinor);
  static Insertable<CatalogItemRow> custom({
    Expression<String>? id,
    Expression<String>? sku,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<String>? categoryName,
    Expression<String>? currencyCode,
    Expression<int>? unitPriceMinor,
    Expression<String>? thumbnailUrl,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sku != null) 'sku': sku,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (categoryName != null) 'category_name': categoryName,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (unitPriceMinor != null) 'unit_price_minor': unitPriceMinor,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CatalogItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? sku,
    Value<String>? name,
    Value<String>? categoryId,
    Value<String>? categoryName,
    Value<String>? currencyCode,
    Value<int>? unitPriceMinor,
    Value<String?>? thumbnailUrl,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return CatalogItemsCompanion(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      currencyCode: currencyCode ?? this.currencyCode,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      isActive: isActive ?? this.isActive,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (categoryName.present) {
      map['category_name'] = Variable<String>(categoryName.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (unitPriceMinor.present) {
      map['unit_price_minor'] = Variable<int>(unitPriceMinor.value);
    }
    if (thumbnailUrl.present) {
      map['thumbnail_url'] = Variable<String>(thumbnailUrl.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogItemsCompanion(')
          ..write('id: $id, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryName: $categoryName, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('thumbnailUrl: $thumbnailUrl, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShiftSessionsTable extends ShiftSessions
    with TableInfo<$ShiftSessionsTable, ShiftSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShiftSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _terminalIdMeta = const VerificationMeta('terminalId');
  @override
  late final GeneratedColumn<String> terminalId = GeneratedColumn<String>(
    'terminal_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES terminal_configs (terminal_id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _batchNumberMeta = const VerificationMeta('batchNumber');
  @override
  late final GeneratedColumn<int> batchNumber = GeneratedColumn<int>(
    'batch_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BatchStatus, String> batchStatus =
      GeneratedColumn<String>(
        'batch_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BatchStatus>($ShiftSessionsTable.$converterbatchStatus);
  static const VerificationMeta _ownerOperatorIdMeta = const VerificationMeta('ownerOperatorId');
  @override
  late final GeneratedColumn<String> ownerOperatorId = GeneratedColumn<String>(
    'owner_operator_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES operators (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _activeOperatorIdMeta = const VerificationMeta('activeOperatorId');
  @override
  late final GeneratedColumn<String> activeOperatorId = GeneratedColumn<String>(
    'active_operator_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES operators (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _openingFloatMinorMeta = const VerificationMeta(
    'openingFloatMinor',
  );
  @override
  late final GeneratedColumn<int> openingFloatMinor = GeneratedColumn<int>(
    'opening_float_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ShiftStatus, String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ShiftStatus>($ShiftSessionsTable.$converterstatus);
  static const VerificationMeta _openedAtServerMsMeta = const VerificationMeta('openedAtServerMs');
  @override
  late final GeneratedColumn<int> openedAtServerMs = GeneratedColumn<int>(
    'opened_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openedAtMonotonicMsMeta = const VerificationMeta(
    'openedAtMonotonicMs',
  );
  @override
  late final GeneratedColumn<int> openedAtMonotonicMs = GeneratedColumn<int>(
    'opened_at_monotonic_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closedAtServerMsMeta = const VerificationMeta('closedAtServerMs');
  @override
  late final GeneratedColumn<int> closedAtServerMs = GeneratedColumn<int>(
    'closed_at_server_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    terminalId,
    batchNumber,
    batchStatus,
    ownerOperatorId,
    activeOperatorId,
    currencyCode,
    openingFloatMinor,
    status,
    openedAtServerMs,
    openedAtMonotonicMs,
    closedAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shift_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShiftSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('terminal_id')) {
      context.handle(
        _terminalIdMeta,
        terminalId.isAcceptableOrUnknown(data['terminal_id']!, _terminalIdMeta),
      );
    } else if (isInserting) {
      context.missing(_terminalIdMeta);
    }
    if (data.containsKey('batch_number')) {
      context.handle(
        _batchNumberMeta,
        batchNumber.isAcceptableOrUnknown(data['batch_number']!, _batchNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_batchNumberMeta);
    }
    if (data.containsKey('owner_operator_id')) {
      context.handle(
        _ownerOperatorIdMeta,
        ownerOperatorId.isAcceptableOrUnknown(data['owner_operator_id']!, _ownerOperatorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerOperatorIdMeta);
    }
    if (data.containsKey('active_operator_id')) {
      context.handle(
        _activeOperatorIdMeta,
        activeOperatorId.isAcceptableOrUnknown(data['active_operator_id']!, _activeOperatorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_activeOperatorIdMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('opening_float_minor')) {
      context.handle(
        _openingFloatMinorMeta,
        openingFloatMinor.isAcceptableOrUnknown(
          data['opening_float_minor']!,
          _openingFloatMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_openingFloatMinorMeta);
    }
    if (data.containsKey('opened_at_server_ms')) {
      context.handle(
        _openedAtServerMsMeta,
        openedAtServerMs.isAcceptableOrUnknown(data['opened_at_server_ms']!, _openedAtServerMsMeta),
      );
    } else if (isInserting) {
      context.missing(_openedAtServerMsMeta);
    }
    if (data.containsKey('opened_at_monotonic_ms')) {
      context.handle(
        _openedAtMonotonicMsMeta,
        openedAtMonotonicMs.isAcceptableOrUnknown(
          data['opened_at_monotonic_ms']!,
          _openedAtMonotonicMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_openedAtMonotonicMsMeta);
    }
    if (data.containsKey('closed_at_server_ms')) {
      context.handle(
        _closedAtServerMsMeta,
        closedAtServerMs.isAcceptableOrUnknown(data['closed_at_server_ms']!, _closedAtServerMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShiftSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShiftSessionRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      terminalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}terminal_id'],
      )!,
      batchNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}batch_number'],
      )!,
      batchStatus: $ShiftSessionsTable.$converterbatchStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}batch_status'],
        )!,
      ),
      ownerOperatorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_operator_id'],
      )!,
      activeOperatorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_operator_id'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      openingFloatMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_float_minor'],
      )!,
      status: $ShiftSessionsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      openedAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_at_server_ms'],
      )!,
      openedAtMonotonicMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_at_monotonic_ms'],
      )!,
      closedAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closed_at_server_ms'],
      ),
    );
  }

  @override
  $ShiftSessionsTable createAlias(String alias) {
    return $ShiftSessionsTable(attachedDatabase, alias);
  }

  static TypeConverter<BatchStatus, String> $converterbatchStatus = batchStatusConverter;
  static TypeConverter<ShiftStatus, String> $converterstatus = shiftStatusConverter;
}

class ShiftSessionRow extends DataClass implements Insertable<ShiftSessionRow> {
  final String id;
  final String terminalId;
  final int batchNumber;
  final BatchStatus batchStatus;
  final String ownerOperatorId;
  final String activeOperatorId;
  final String currencyCode;
  final int openingFloatMinor;
  final ShiftStatus status;
  final int openedAtServerMs;
  final int openedAtMonotonicMs;
  final int? closedAtServerMs;
  const ShiftSessionRow({
    required this.id,
    required this.terminalId,
    required this.batchNumber,
    required this.batchStatus,
    required this.ownerOperatorId,
    required this.activeOperatorId,
    required this.currencyCode,
    required this.openingFloatMinor,
    required this.status,
    required this.openedAtServerMs,
    required this.openedAtMonotonicMs,
    this.closedAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['terminal_id'] = Variable<String>(terminalId);
    map['batch_number'] = Variable<int>(batchNumber);
    {
      map['batch_status'] = Variable<String>(
        $ShiftSessionsTable.$converterbatchStatus.toSql(batchStatus),
      );
    }
    map['owner_operator_id'] = Variable<String>(ownerOperatorId);
    map['active_operator_id'] = Variable<String>(activeOperatorId);
    map['currency_code'] = Variable<String>(currencyCode);
    map['opening_float_minor'] = Variable<int>(openingFloatMinor);
    {
      map['status'] = Variable<String>($ShiftSessionsTable.$converterstatus.toSql(status));
    }
    map['opened_at_server_ms'] = Variable<int>(openedAtServerMs);
    map['opened_at_monotonic_ms'] = Variable<int>(openedAtMonotonicMs);
    if (!nullToAbsent || closedAtServerMs != null) {
      map['closed_at_server_ms'] = Variable<int>(closedAtServerMs);
    }
    return map;
  }

  ShiftSessionsCompanion toCompanion(bool nullToAbsent) {
    return ShiftSessionsCompanion(
      id: Value(id),
      terminalId: Value(terminalId),
      batchNumber: Value(batchNumber),
      batchStatus: Value(batchStatus),
      ownerOperatorId: Value(ownerOperatorId),
      activeOperatorId: Value(activeOperatorId),
      currencyCode: Value(currencyCode),
      openingFloatMinor: Value(openingFloatMinor),
      status: Value(status),
      openedAtServerMs: Value(openedAtServerMs),
      openedAtMonotonicMs: Value(openedAtMonotonicMs),
      closedAtServerMs: closedAtServerMs == null && nullToAbsent
          ? const Value.absent()
          : Value(closedAtServerMs),
    );
  }

  factory ShiftSessionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShiftSessionRow(
      id: serializer.fromJson<String>(json['id']),
      terminalId: serializer.fromJson<String>(json['terminalId']),
      batchNumber: serializer.fromJson<int>(json['batchNumber']),
      batchStatus: serializer.fromJson<BatchStatus>(json['batchStatus']),
      ownerOperatorId: serializer.fromJson<String>(json['ownerOperatorId']),
      activeOperatorId: serializer.fromJson<String>(json['activeOperatorId']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      openingFloatMinor: serializer.fromJson<int>(json['openingFloatMinor']),
      status: serializer.fromJson<ShiftStatus>(json['status']),
      openedAtServerMs: serializer.fromJson<int>(json['openedAtServerMs']),
      openedAtMonotonicMs: serializer.fromJson<int>(json['openedAtMonotonicMs']),
      closedAtServerMs: serializer.fromJson<int?>(json['closedAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'terminalId': serializer.toJson<String>(terminalId),
      'batchNumber': serializer.toJson<int>(batchNumber),
      'batchStatus': serializer.toJson<BatchStatus>(batchStatus),
      'ownerOperatorId': serializer.toJson<String>(ownerOperatorId),
      'activeOperatorId': serializer.toJson<String>(activeOperatorId),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'openingFloatMinor': serializer.toJson<int>(openingFloatMinor),
      'status': serializer.toJson<ShiftStatus>(status),
      'openedAtServerMs': serializer.toJson<int>(openedAtServerMs),
      'openedAtMonotonicMs': serializer.toJson<int>(openedAtMonotonicMs),
      'closedAtServerMs': serializer.toJson<int?>(closedAtServerMs),
    };
  }

  ShiftSessionRow copyWith({
    String? id,
    String? terminalId,
    int? batchNumber,
    BatchStatus? batchStatus,
    String? ownerOperatorId,
    String? activeOperatorId,
    String? currencyCode,
    int? openingFloatMinor,
    ShiftStatus? status,
    int? openedAtServerMs,
    int? openedAtMonotonicMs,
    Value<int?> closedAtServerMs = const Value.absent(),
  }) => ShiftSessionRow(
    id: id ?? this.id,
    terminalId: terminalId ?? this.terminalId,
    batchNumber: batchNumber ?? this.batchNumber,
    batchStatus: batchStatus ?? this.batchStatus,
    ownerOperatorId: ownerOperatorId ?? this.ownerOperatorId,
    activeOperatorId: activeOperatorId ?? this.activeOperatorId,
    currencyCode: currencyCode ?? this.currencyCode,
    openingFloatMinor: openingFloatMinor ?? this.openingFloatMinor,
    status: status ?? this.status,
    openedAtServerMs: openedAtServerMs ?? this.openedAtServerMs,
    openedAtMonotonicMs: openedAtMonotonicMs ?? this.openedAtMonotonicMs,
    closedAtServerMs: closedAtServerMs.present ? closedAtServerMs.value : this.closedAtServerMs,
  );
  ShiftSessionRow copyWithCompanion(ShiftSessionsCompanion data) {
    return ShiftSessionRow(
      id: data.id.present ? data.id.value : this.id,
      terminalId: data.terminalId.present ? data.terminalId.value : this.terminalId,
      batchNumber: data.batchNumber.present ? data.batchNumber.value : this.batchNumber,
      batchStatus: data.batchStatus.present ? data.batchStatus.value : this.batchStatus,
      ownerOperatorId: data.ownerOperatorId.present
          ? data.ownerOperatorId.value
          : this.ownerOperatorId,
      activeOperatorId: data.activeOperatorId.present
          ? data.activeOperatorId.value
          : this.activeOperatorId,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      openingFloatMinor: data.openingFloatMinor.present
          ? data.openingFloatMinor.value
          : this.openingFloatMinor,
      status: data.status.present ? data.status.value : this.status,
      openedAtServerMs: data.openedAtServerMs.present
          ? data.openedAtServerMs.value
          : this.openedAtServerMs,
      openedAtMonotonicMs: data.openedAtMonotonicMs.present
          ? data.openedAtMonotonicMs.value
          : this.openedAtMonotonicMs,
      closedAtServerMs: data.closedAtServerMs.present
          ? data.closedAtServerMs.value
          : this.closedAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShiftSessionRow(')
          ..write('id: $id, ')
          ..write('terminalId: $terminalId, ')
          ..write('batchNumber: $batchNumber, ')
          ..write('batchStatus: $batchStatus, ')
          ..write('ownerOperatorId: $ownerOperatorId, ')
          ..write('activeOperatorId: $activeOperatorId, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('openingFloatMinor: $openingFloatMinor, ')
          ..write('status: $status, ')
          ..write('openedAtServerMs: $openedAtServerMs, ')
          ..write('openedAtMonotonicMs: $openedAtMonotonicMs, ')
          ..write('closedAtServerMs: $closedAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    terminalId,
    batchNumber,
    batchStatus,
    ownerOperatorId,
    activeOperatorId,
    currencyCode,
    openingFloatMinor,
    status,
    openedAtServerMs,
    openedAtMonotonicMs,
    closedAtServerMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShiftSessionRow &&
          other.id == this.id &&
          other.terminalId == this.terminalId &&
          other.batchNumber == this.batchNumber &&
          other.batchStatus == this.batchStatus &&
          other.ownerOperatorId == this.ownerOperatorId &&
          other.activeOperatorId == this.activeOperatorId &&
          other.currencyCode == this.currencyCode &&
          other.openingFloatMinor == this.openingFloatMinor &&
          other.status == this.status &&
          other.openedAtServerMs == this.openedAtServerMs &&
          other.openedAtMonotonicMs == this.openedAtMonotonicMs &&
          other.closedAtServerMs == this.closedAtServerMs);
}

class ShiftSessionsCompanion extends UpdateCompanion<ShiftSessionRow> {
  final Value<String> id;
  final Value<String> terminalId;
  final Value<int> batchNumber;
  final Value<BatchStatus> batchStatus;
  final Value<String> ownerOperatorId;
  final Value<String> activeOperatorId;
  final Value<String> currencyCode;
  final Value<int> openingFloatMinor;
  final Value<ShiftStatus> status;
  final Value<int> openedAtServerMs;
  final Value<int> openedAtMonotonicMs;
  final Value<int?> closedAtServerMs;
  final Value<int> rowid;
  const ShiftSessionsCompanion({
    this.id = const Value.absent(),
    this.terminalId = const Value.absent(),
    this.batchNumber = const Value.absent(),
    this.batchStatus = const Value.absent(),
    this.ownerOperatorId = const Value.absent(),
    this.activeOperatorId = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.openingFloatMinor = const Value.absent(),
    this.status = const Value.absent(),
    this.openedAtServerMs = const Value.absent(),
    this.openedAtMonotonicMs = const Value.absent(),
    this.closedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShiftSessionsCompanion.insert({
    required String id,
    required String terminalId,
    required int batchNumber,
    required BatchStatus batchStatus,
    required String ownerOperatorId,
    required String activeOperatorId,
    required String currencyCode,
    required int openingFloatMinor,
    required ShiftStatus status,
    required int openedAtServerMs,
    required int openedAtMonotonicMs,
    this.closedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       terminalId = Value(terminalId),
       batchNumber = Value(batchNumber),
       batchStatus = Value(batchStatus),
       ownerOperatorId = Value(ownerOperatorId),
       activeOperatorId = Value(activeOperatorId),
       currencyCode = Value(currencyCode),
       openingFloatMinor = Value(openingFloatMinor),
       status = Value(status),
       openedAtServerMs = Value(openedAtServerMs),
       openedAtMonotonicMs = Value(openedAtMonotonicMs);
  static Insertable<ShiftSessionRow> custom({
    Expression<String>? id,
    Expression<String>? terminalId,
    Expression<int>? batchNumber,
    Expression<String>? batchStatus,
    Expression<String>? ownerOperatorId,
    Expression<String>? activeOperatorId,
    Expression<String>? currencyCode,
    Expression<int>? openingFloatMinor,
    Expression<String>? status,
    Expression<int>? openedAtServerMs,
    Expression<int>? openedAtMonotonicMs,
    Expression<int>? closedAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (terminalId != null) 'terminal_id': terminalId,
      if (batchNumber != null) 'batch_number': batchNumber,
      if (batchStatus != null) 'batch_status': batchStatus,
      if (ownerOperatorId != null) 'owner_operator_id': ownerOperatorId,
      if (activeOperatorId != null) 'active_operator_id': activeOperatorId,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (openingFloatMinor != null) 'opening_float_minor': openingFloatMinor,
      if (status != null) 'status': status,
      if (openedAtServerMs != null) 'opened_at_server_ms': openedAtServerMs,
      if (openedAtMonotonicMs != null) 'opened_at_monotonic_ms': openedAtMonotonicMs,
      if (closedAtServerMs != null) 'closed_at_server_ms': closedAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShiftSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? terminalId,
    Value<int>? batchNumber,
    Value<BatchStatus>? batchStatus,
    Value<String>? ownerOperatorId,
    Value<String>? activeOperatorId,
    Value<String>? currencyCode,
    Value<int>? openingFloatMinor,
    Value<ShiftStatus>? status,
    Value<int>? openedAtServerMs,
    Value<int>? openedAtMonotonicMs,
    Value<int?>? closedAtServerMs,
    Value<int>? rowid,
  }) {
    return ShiftSessionsCompanion(
      id: id ?? this.id,
      terminalId: terminalId ?? this.terminalId,
      batchNumber: batchNumber ?? this.batchNumber,
      batchStatus: batchStatus ?? this.batchStatus,
      ownerOperatorId: ownerOperatorId ?? this.ownerOperatorId,
      activeOperatorId: activeOperatorId ?? this.activeOperatorId,
      currencyCode: currencyCode ?? this.currencyCode,
      openingFloatMinor: openingFloatMinor ?? this.openingFloatMinor,
      status: status ?? this.status,
      openedAtServerMs: openedAtServerMs ?? this.openedAtServerMs,
      openedAtMonotonicMs: openedAtMonotonicMs ?? this.openedAtMonotonicMs,
      closedAtServerMs: closedAtServerMs ?? this.closedAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (terminalId.present) {
      map['terminal_id'] = Variable<String>(terminalId.value);
    }
    if (batchNumber.present) {
      map['batch_number'] = Variable<int>(batchNumber.value);
    }
    if (batchStatus.present) {
      map['batch_status'] = Variable<String>(
        $ShiftSessionsTable.$converterbatchStatus.toSql(batchStatus.value),
      );
    }
    if (ownerOperatorId.present) {
      map['owner_operator_id'] = Variable<String>(ownerOperatorId.value);
    }
    if (activeOperatorId.present) {
      map['active_operator_id'] = Variable<String>(activeOperatorId.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (openingFloatMinor.present) {
      map['opening_float_minor'] = Variable<int>(openingFloatMinor.value);
    }
    if (status.present) {
      map['status'] = Variable<String>($ShiftSessionsTable.$converterstatus.toSql(status.value));
    }
    if (openedAtServerMs.present) {
      map['opened_at_server_ms'] = Variable<int>(openedAtServerMs.value);
    }
    if (openedAtMonotonicMs.present) {
      map['opened_at_monotonic_ms'] = Variable<int>(openedAtMonotonicMs.value);
    }
    if (closedAtServerMs.present) {
      map['closed_at_server_ms'] = Variable<int>(closedAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShiftSessionsCompanion(')
          ..write('id: $id, ')
          ..write('terminalId: $terminalId, ')
          ..write('batchNumber: $batchNumber, ')
          ..write('batchStatus: $batchStatus, ')
          ..write('ownerOperatorId: $ownerOperatorId, ')
          ..write('activeOperatorId: $activeOperatorId, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('openingFloatMinor: $openingFloatMinor, ')
          ..write('status: $status, ')
          ..write('openedAtServerMs: $openedAtServerMs, ')
          ..write('openedAtMonotonicMs: $openedAtMonotonicMs, ')
          ..write('closedAtServerMs: $closedAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrdersTable extends Orders with TableInfo<$OrdersTable, OrderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrdersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receiptNumberMeta = const VerificationMeta('receiptNumber');
  @override
  late final GeneratedColumn<String> receiptNumber = GeneratedColumn<String>(
    'receipt_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftIdMeta = const VerificationMeta('shiftId');
  @override
  late final GeneratedColumn<String> shiftId = GeneratedColumn<String>(
    'shift_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shift_sessions (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _resellerIdMeta = const VerificationMeta('resellerId');
  @override
  late final GeneratedColumn<String> resellerId = GeneratedColumn<String>(
    'reseller_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES operators (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _operatorIdMeta = const VerificationMeta('operatorId');
  @override
  late final GeneratedColumn<String> operatorId = GeneratedColumn<String>(
    'operator_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES operators (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heldCouponJsonMeta = const VerificationMeta('heldCouponJson');
  @override
  late final GeneratedColumn<String> heldCouponJson = GeneratedColumn<String>(
    'held_coupon_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _heldBookingJsonMeta = const VerificationMeta('heldBookingJson');
  @override
  late final GeneratedColumn<String> heldBookingJson = GeneratedColumn<String>(
    'held_booking_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resellerBookingJsonMeta = const VerificationMeta(
    'resellerBookingJson',
  );
  @override
  late final GeneratedColumn<String> resellerBookingJson = GeneratedColumn<String>(
    'reseller_booking_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resellerBookingCodeMeta = const VerificationMeta(
    'resellerBookingCode',
  );
  @override
  late final GeneratedColumn<String> resellerBookingCode = GeneratedColumn<String>(
    'reseller_booking_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _taxLabelMeta = const VerificationMeta('taxLabel');
  @override
  late final GeneratedColumn<String> taxLabel = GeneratedColumn<String>(
    'tax_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taxBasisPointsMeta = const VerificationMeta('taxBasisPoints');
  @override
  late final GeneratedColumn<int> taxBasisPoints = GeneratedColumn<int>(
    'tax_basis_points',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subtotalMinorMeta = const VerificationMeta('subtotalMinor');
  @override
  late final GeneratedColumn<int> subtotalMinor = GeneratedColumn<int>(
    'subtotal_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DiscountMode, String> discountMode =
      GeneratedColumn<String>(
        'discount_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DiscountMode>($OrdersTable.$converterdiscountMode);
  static const VerificationMeta _discountMinorMeta = const VerificationMeta('discountMinor');
  @override
  late final GeneratedColumn<int> discountMinor = GeneratedColumn<int>(
    'discount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _netTaxableMinorMeta = const VerificationMeta('netTaxableMinor');
  @override
  late final GeneratedColumn<int> netTaxableMinor = GeneratedColumn<int>(
    'net_taxable_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taxMinorMeta = const VerificationMeta('taxMinor');
  @override
  late final GeneratedColumn<int> taxMinor = GeneratedColumn<int>(
    'tax_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cashRoundingMinorMeta = const VerificationMeta(
    'cashRoundingMinor',
  );
  @override
  late final GeneratedColumn<int> cashRoundingMinor = GeneratedColumn<int>(
    'cash_rounding_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mdrMinorMeta = const VerificationMeta('mdrMinor');
  @override
  late final GeneratedColumn<int> mdrMinor = GeneratedColumn<int>(
    'mdr_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _depositPaidMinorMeta = const VerificationMeta('depositPaidMinor');
  @override
  late final GeneratedColumn<int> depositPaidMinor = GeneratedColumn<int>(
    'deposit_paid_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalMinorMeta = const VerificationMeta('totalMinor');
  @override
  late final GeneratedColumn<int> totalMinor = GeneratedColumn<int>(
    'total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refundableRemainingMinorMeta = const VerificationMeta(
    'refundableRemainingMinor',
  );
  @override
  late final GeneratedColumn<int> refundableRemainingMinor = GeneratedColumn<int>(
    'refundable_remaining_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OrderStatus, String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<OrderStatus>($OrdersTable.$converterstatus);
  static const VerificationMeta _versionMeta = const VerificationMeta('version');
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(1),
  );
  static const VerificationMeta _createdAtServerMsMeta = const VerificationMeta(
    'createdAtServerMs',
  );
  @override
  late final GeneratedColumn<int> createdAtServerMs = GeneratedColumn<int>(
    'created_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtServerMsMeta = const VerificationMeta(
    'updatedAtServerMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtServerMs = GeneratedColumn<int>(
    'updated_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    receiptNumber,
    shiftId,
    resellerId,
    operatorId,
    note,
    heldCouponJson,
    heldBookingJson,
    resellerBookingJson,
    resellerBookingCode,
    currencyCode,
    taxLabel,
    taxBasisPoints,
    subtotalMinor,
    discountMode,
    discountMinor,
    netTaxableMinor,
    taxMinor,
    cashRoundingMinor,
    mdrMinor,
    depositPaidMinor,
    totalMinor,
    refundableRemainingMinor,
    status,
    version,
    createdAtServerMs,
    updatedAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'orders';
  @override
  VerificationContext validateIntegrity(Insertable<OrderRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('receipt_number')) {
      context.handle(
        _receiptNumberMeta,
        receiptNumber.isAcceptableOrUnknown(data['receipt_number']!, _receiptNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_receiptNumberMeta);
    }
    if (data.containsKey('shift_id')) {
      context.handle(_shiftIdMeta, shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta));
    }
    if (data.containsKey('reseller_id')) {
      context.handle(
        _resellerIdMeta,
        resellerId.isAcceptableOrUnknown(data['reseller_id']!, _resellerIdMeta),
      );
    }
    if (data.containsKey('operator_id')) {
      context.handle(
        _operatorIdMeta,
        operatorId.isAcceptableOrUnknown(data['operator_id']!, _operatorIdMeta),
      );
    } else if (isInserting) {
      context.missing(_operatorIdMeta);
    }
    if (data.containsKey('note')) {
      context.handle(_noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('held_coupon_json')) {
      context.handle(
        _heldCouponJsonMeta,
        heldCouponJson.isAcceptableOrUnknown(data['held_coupon_json']!, _heldCouponJsonMeta),
      );
    }
    if (data.containsKey('held_booking_json')) {
      context.handle(
        _heldBookingJsonMeta,
        heldBookingJson.isAcceptableOrUnknown(data['held_booking_json']!, _heldBookingJsonMeta),
      );
    }
    if (data.containsKey('reseller_booking_json')) {
      context.handle(
        _resellerBookingJsonMeta,
        resellerBookingJson.isAcceptableOrUnknown(
          data['reseller_booking_json']!,
          _resellerBookingJsonMeta,
        ),
      );
    }
    if (data.containsKey('reseller_booking_code')) {
      context.handle(
        _resellerBookingCodeMeta,
        resellerBookingCode.isAcceptableOrUnknown(
          data['reseller_booking_code']!,
          _resellerBookingCodeMeta,
        ),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('tax_label')) {
      context.handle(
        _taxLabelMeta,
        taxLabel.isAcceptableOrUnknown(data['tax_label']!, _taxLabelMeta),
      );
    } else if (isInserting) {
      context.missing(_taxLabelMeta);
    }
    if (data.containsKey('tax_basis_points')) {
      context.handle(
        _taxBasisPointsMeta,
        taxBasisPoints.isAcceptableOrUnknown(data['tax_basis_points']!, _taxBasisPointsMeta),
      );
    } else if (isInserting) {
      context.missing(_taxBasisPointsMeta);
    }
    if (data.containsKey('subtotal_minor')) {
      context.handle(
        _subtotalMinorMeta,
        subtotalMinor.isAcceptableOrUnknown(data['subtotal_minor']!, _subtotalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_subtotalMinorMeta);
    }
    if (data.containsKey('discount_minor')) {
      context.handle(
        _discountMinorMeta,
        discountMinor.isAcceptableOrUnknown(data['discount_minor']!, _discountMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_discountMinorMeta);
    }
    if (data.containsKey('net_taxable_minor')) {
      context.handle(
        _netTaxableMinorMeta,
        netTaxableMinor.isAcceptableOrUnknown(data['net_taxable_minor']!, _netTaxableMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_netTaxableMinorMeta);
    }
    if (data.containsKey('tax_minor')) {
      context.handle(
        _taxMinorMeta,
        taxMinor.isAcceptableOrUnknown(data['tax_minor']!, _taxMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_taxMinorMeta);
    }
    if (data.containsKey('cash_rounding_minor')) {
      context.handle(
        _cashRoundingMinorMeta,
        cashRoundingMinor.isAcceptableOrUnknown(
          data['cash_rounding_minor']!,
          _cashRoundingMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cashRoundingMinorMeta);
    }
    if (data.containsKey('mdr_minor')) {
      context.handle(
        _mdrMinorMeta,
        mdrMinor.isAcceptableOrUnknown(data['mdr_minor']!, _mdrMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_mdrMinorMeta);
    }
    if (data.containsKey('deposit_paid_minor')) {
      context.handle(
        _depositPaidMinorMeta,
        depositPaidMinor.isAcceptableOrUnknown(data['deposit_paid_minor']!, _depositPaidMinorMeta),
      );
    }
    if (data.containsKey('total_minor')) {
      context.handle(
        _totalMinorMeta,
        totalMinor.isAcceptableOrUnknown(data['total_minor']!, _totalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMinorMeta);
    }
    if (data.containsKey('refundable_remaining_minor')) {
      context.handle(
        _refundableRemainingMinorMeta,
        refundableRemainingMinor.isAcceptableOrUnknown(
          data['refundable_remaining_minor']!,
          _refundableRemainingMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_refundableRemainingMinorMeta);
    }
    if (data.containsKey('version')) {
      context.handle(_versionMeta, version.isAcceptableOrUnknown(data['version']!, _versionMeta));
    }
    if (data.containsKey('created_at_server_ms')) {
      context.handle(
        _createdAtServerMsMeta,
        createdAtServerMs.isAcceptableOrUnknown(
          data['created_at_server_ms']!,
          _createdAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtServerMsMeta);
    }
    if (data.containsKey('updated_at_server_ms')) {
      context.handle(
        _updatedAtServerMsMeta,
        updatedAtServerMs.isAcceptableOrUnknown(
          data['updated_at_server_ms']!,
          _updatedAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtServerMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OrderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrderRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      receiptNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}receipt_number'],
      )!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      ),
      resellerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reseller_id'],
      ),
      operatorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operator_id'],
      )!,
      note: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}note']),
      heldCouponJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}held_coupon_json'],
      ),
      heldBookingJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}held_booking_json'],
      ),
      resellerBookingJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reseller_booking_json'],
      ),
      resellerBookingCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reseller_booking_code'],
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      taxLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tax_label'],
      )!,
      taxBasisPoints: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_basis_points'],
      )!,
      subtotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtotal_minor'],
      )!,
      discountMode: $OrdersTable.$converterdiscountMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}discount_mode'],
        )!,
      ),
      discountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_minor'],
      )!,
      netTaxableMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}net_taxable_minor'],
      )!,
      taxMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_minor'],
      )!,
      cashRoundingMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_rounding_minor'],
      )!,
      mdrMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mdr_minor'],
      )!,
      depositPaidMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deposit_paid_minor'],
      ),
      totalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_minor'],
      )!,
      refundableRemainingMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}refundable_remaining_minor'],
      )!,
      status: $OrdersTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_server_ms'],
      )!,
      updatedAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_server_ms'],
      )!,
    );
  }

  @override
  $OrdersTable createAlias(String alias) {
    return $OrdersTable(attachedDatabase, alias);
  }

  static TypeConverter<DiscountMode, String> $converterdiscountMode = discountModeConverter;
  static TypeConverter<OrderStatus, String> $converterstatus = orderStatusConverter;
}

class OrderRow extends DataClass implements Insertable<OrderRow> {
  final String id;
  final String receiptNumber;
  final String? shiftId;
  final String? resellerId;
  final String operatorId;
  final String? note;
  final String? heldCouponJson;
  final String? heldBookingJson;
  final String? resellerBookingJson;
  final String? resellerBookingCode;
  final String currencyCode;
  final String taxLabel;
  final int taxBasisPoints;
  final int subtotalMinor;
  final DiscountMode discountMode;
  final int discountMinor;
  final int netTaxableMinor;
  final int taxMinor;
  final int cashRoundingMinor;
  final int mdrMinor;
  final int? depositPaidMinor;
  final int totalMinor;
  final int refundableRemainingMinor;
  final OrderStatus status;
  final int version;
  final int createdAtServerMs;
  final int updatedAtServerMs;
  const OrderRow({
    required this.id,
    required this.receiptNumber,
    this.shiftId,
    this.resellerId,
    required this.operatorId,
    this.note,
    this.heldCouponJson,
    this.heldBookingJson,
    this.resellerBookingJson,
    this.resellerBookingCode,
    required this.currencyCode,
    required this.taxLabel,
    required this.taxBasisPoints,
    required this.subtotalMinor,
    required this.discountMode,
    required this.discountMinor,
    required this.netTaxableMinor,
    required this.taxMinor,
    required this.cashRoundingMinor,
    required this.mdrMinor,
    this.depositPaidMinor,
    required this.totalMinor,
    required this.refundableRemainingMinor,
    required this.status,
    required this.version,
    required this.createdAtServerMs,
    required this.updatedAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['receipt_number'] = Variable<String>(receiptNumber);
    if (!nullToAbsent || shiftId != null) {
      map['shift_id'] = Variable<String>(shiftId);
    }
    if (!nullToAbsent || resellerId != null) {
      map['reseller_id'] = Variable<String>(resellerId);
    }
    map['operator_id'] = Variable<String>(operatorId);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || heldCouponJson != null) {
      map['held_coupon_json'] = Variable<String>(heldCouponJson);
    }
    if (!nullToAbsent || heldBookingJson != null) {
      map['held_booking_json'] = Variable<String>(heldBookingJson);
    }
    if (!nullToAbsent || resellerBookingJson != null) {
      map['reseller_booking_json'] = Variable<String>(resellerBookingJson);
    }
    if (!nullToAbsent || resellerBookingCode != null) {
      map['reseller_booking_code'] = Variable<String>(resellerBookingCode);
    }
    map['currency_code'] = Variable<String>(currencyCode);
    map['tax_label'] = Variable<String>(taxLabel);
    map['tax_basis_points'] = Variable<int>(taxBasisPoints);
    map['subtotal_minor'] = Variable<int>(subtotalMinor);
    {
      map['discount_mode'] = Variable<String>(
        $OrdersTable.$converterdiscountMode.toSql(discountMode),
      );
    }
    map['discount_minor'] = Variable<int>(discountMinor);
    map['net_taxable_minor'] = Variable<int>(netTaxableMinor);
    map['tax_minor'] = Variable<int>(taxMinor);
    map['cash_rounding_minor'] = Variable<int>(cashRoundingMinor);
    map['mdr_minor'] = Variable<int>(mdrMinor);
    if (!nullToAbsent || depositPaidMinor != null) {
      map['deposit_paid_minor'] = Variable<int>(depositPaidMinor);
    }
    map['total_minor'] = Variable<int>(totalMinor);
    map['refundable_remaining_minor'] = Variable<int>(refundableRemainingMinor);
    {
      map['status'] = Variable<String>($OrdersTable.$converterstatus.toSql(status));
    }
    map['version'] = Variable<int>(version);
    map['created_at_server_ms'] = Variable<int>(createdAtServerMs);
    map['updated_at_server_ms'] = Variable<int>(updatedAtServerMs);
    return map;
  }

  OrdersCompanion toCompanion(bool nullToAbsent) {
    return OrdersCompanion(
      id: Value(id),
      receiptNumber: Value(receiptNumber),
      shiftId: shiftId == null && nullToAbsent ? const Value.absent() : Value(shiftId),
      resellerId: resellerId == null && nullToAbsent ? const Value.absent() : Value(resellerId),
      operatorId: Value(operatorId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      heldCouponJson: heldCouponJson == null && nullToAbsent
          ? const Value.absent()
          : Value(heldCouponJson),
      heldBookingJson: heldBookingJson == null && nullToAbsent
          ? const Value.absent()
          : Value(heldBookingJson),
      resellerBookingJson: resellerBookingJson == null && nullToAbsent
          ? const Value.absent()
          : Value(resellerBookingJson),
      resellerBookingCode: resellerBookingCode == null && nullToAbsent
          ? const Value.absent()
          : Value(resellerBookingCode),
      currencyCode: Value(currencyCode),
      taxLabel: Value(taxLabel),
      taxBasisPoints: Value(taxBasisPoints),
      subtotalMinor: Value(subtotalMinor),
      discountMode: Value(discountMode),
      discountMinor: Value(discountMinor),
      netTaxableMinor: Value(netTaxableMinor),
      taxMinor: Value(taxMinor),
      cashRoundingMinor: Value(cashRoundingMinor),
      mdrMinor: Value(mdrMinor),
      depositPaidMinor: depositPaidMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(depositPaidMinor),
      totalMinor: Value(totalMinor),
      refundableRemainingMinor: Value(refundableRemainingMinor),
      status: Value(status),
      version: Value(version),
      createdAtServerMs: Value(createdAtServerMs),
      updatedAtServerMs: Value(updatedAtServerMs),
    );
  }

  factory OrderRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrderRow(
      id: serializer.fromJson<String>(json['id']),
      receiptNumber: serializer.fromJson<String>(json['receiptNumber']),
      shiftId: serializer.fromJson<String?>(json['shiftId']),
      resellerId: serializer.fromJson<String?>(json['resellerId']),
      operatorId: serializer.fromJson<String>(json['operatorId']),
      note: serializer.fromJson<String?>(json['note']),
      heldCouponJson: serializer.fromJson<String?>(json['heldCouponJson']),
      heldBookingJson: serializer.fromJson<String?>(json['heldBookingJson']),
      resellerBookingJson: serializer.fromJson<String?>(json['resellerBookingJson']),
      resellerBookingCode: serializer.fromJson<String?>(json['resellerBookingCode']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      taxLabel: serializer.fromJson<String>(json['taxLabel']),
      taxBasisPoints: serializer.fromJson<int>(json['taxBasisPoints']),
      subtotalMinor: serializer.fromJson<int>(json['subtotalMinor']),
      discountMode: serializer.fromJson<DiscountMode>(json['discountMode']),
      discountMinor: serializer.fromJson<int>(json['discountMinor']),
      netTaxableMinor: serializer.fromJson<int>(json['netTaxableMinor']),
      taxMinor: serializer.fromJson<int>(json['taxMinor']),
      cashRoundingMinor: serializer.fromJson<int>(json['cashRoundingMinor']),
      mdrMinor: serializer.fromJson<int>(json['mdrMinor']),
      depositPaidMinor: serializer.fromJson<int?>(json['depositPaidMinor']),
      totalMinor: serializer.fromJson<int>(json['totalMinor']),
      refundableRemainingMinor: serializer.fromJson<int>(json['refundableRemainingMinor']),
      status: serializer.fromJson<OrderStatus>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      createdAtServerMs: serializer.fromJson<int>(json['createdAtServerMs']),
      updatedAtServerMs: serializer.fromJson<int>(json['updatedAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'receiptNumber': serializer.toJson<String>(receiptNumber),
      'shiftId': serializer.toJson<String?>(shiftId),
      'resellerId': serializer.toJson<String?>(resellerId),
      'operatorId': serializer.toJson<String>(operatorId),
      'note': serializer.toJson<String?>(note),
      'heldCouponJson': serializer.toJson<String?>(heldCouponJson),
      'heldBookingJson': serializer.toJson<String?>(heldBookingJson),
      'resellerBookingJson': serializer.toJson<String?>(resellerBookingJson),
      'resellerBookingCode': serializer.toJson<String?>(resellerBookingCode),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'taxLabel': serializer.toJson<String>(taxLabel),
      'taxBasisPoints': serializer.toJson<int>(taxBasisPoints),
      'subtotalMinor': serializer.toJson<int>(subtotalMinor),
      'discountMode': serializer.toJson<DiscountMode>(discountMode),
      'discountMinor': serializer.toJson<int>(discountMinor),
      'netTaxableMinor': serializer.toJson<int>(netTaxableMinor),
      'taxMinor': serializer.toJson<int>(taxMinor),
      'cashRoundingMinor': serializer.toJson<int>(cashRoundingMinor),
      'mdrMinor': serializer.toJson<int>(mdrMinor),
      'depositPaidMinor': serializer.toJson<int?>(depositPaidMinor),
      'totalMinor': serializer.toJson<int>(totalMinor),
      'refundableRemainingMinor': serializer.toJson<int>(refundableRemainingMinor),
      'status': serializer.toJson<OrderStatus>(status),
      'version': serializer.toJson<int>(version),
      'createdAtServerMs': serializer.toJson<int>(createdAtServerMs),
      'updatedAtServerMs': serializer.toJson<int>(updatedAtServerMs),
    };
  }

  OrderRow copyWith({
    String? id,
    String? receiptNumber,
    Value<String?> shiftId = const Value.absent(),
    Value<String?> resellerId = const Value.absent(),
    String? operatorId,
    Value<String?> note = const Value.absent(),
    Value<String?> heldCouponJson = const Value.absent(),
    Value<String?> heldBookingJson = const Value.absent(),
    Value<String?> resellerBookingJson = const Value.absent(),
    Value<String?> resellerBookingCode = const Value.absent(),
    String? currencyCode,
    String? taxLabel,
    int? taxBasisPoints,
    int? subtotalMinor,
    DiscountMode? discountMode,
    int? discountMinor,
    int? netTaxableMinor,
    int? taxMinor,
    int? cashRoundingMinor,
    int? mdrMinor,
    Value<int?> depositPaidMinor = const Value.absent(),
    int? totalMinor,
    int? refundableRemainingMinor,
    OrderStatus? status,
    int? version,
    int? createdAtServerMs,
    int? updatedAtServerMs,
  }) => OrderRow(
    id: id ?? this.id,
    receiptNumber: receiptNumber ?? this.receiptNumber,
    shiftId: shiftId.present ? shiftId.value : this.shiftId,
    resellerId: resellerId.present ? resellerId.value : this.resellerId,
    operatorId: operatorId ?? this.operatorId,
    note: note.present ? note.value : this.note,
    heldCouponJson: heldCouponJson.present ? heldCouponJson.value : this.heldCouponJson,
    heldBookingJson: heldBookingJson.present ? heldBookingJson.value : this.heldBookingJson,
    resellerBookingJson: resellerBookingJson.present
        ? resellerBookingJson.value
        : this.resellerBookingJson,
    resellerBookingCode: resellerBookingCode.present
        ? resellerBookingCode.value
        : this.resellerBookingCode,
    currencyCode: currencyCode ?? this.currencyCode,
    taxLabel: taxLabel ?? this.taxLabel,
    taxBasisPoints: taxBasisPoints ?? this.taxBasisPoints,
    subtotalMinor: subtotalMinor ?? this.subtotalMinor,
    discountMode: discountMode ?? this.discountMode,
    discountMinor: discountMinor ?? this.discountMinor,
    netTaxableMinor: netTaxableMinor ?? this.netTaxableMinor,
    taxMinor: taxMinor ?? this.taxMinor,
    cashRoundingMinor: cashRoundingMinor ?? this.cashRoundingMinor,
    mdrMinor: mdrMinor ?? this.mdrMinor,
    depositPaidMinor: depositPaidMinor.present ? depositPaidMinor.value : this.depositPaidMinor,
    totalMinor: totalMinor ?? this.totalMinor,
    refundableRemainingMinor: refundableRemainingMinor ?? this.refundableRemainingMinor,
    status: status ?? this.status,
    version: version ?? this.version,
    createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
    updatedAtServerMs: updatedAtServerMs ?? this.updatedAtServerMs,
  );
  OrderRow copyWithCompanion(OrdersCompanion data) {
    return OrderRow(
      id: data.id.present ? data.id.value : this.id,
      receiptNumber: data.receiptNumber.present ? data.receiptNumber.value : this.receiptNumber,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      resellerId: data.resellerId.present ? data.resellerId.value : this.resellerId,
      operatorId: data.operatorId.present ? data.operatorId.value : this.operatorId,
      note: data.note.present ? data.note.value : this.note,
      heldCouponJson: data.heldCouponJson.present ? data.heldCouponJson.value : this.heldCouponJson,
      heldBookingJson: data.heldBookingJson.present
          ? data.heldBookingJson.value
          : this.heldBookingJson,
      resellerBookingJson: data.resellerBookingJson.present
          ? data.resellerBookingJson.value
          : this.resellerBookingJson,
      resellerBookingCode: data.resellerBookingCode.present
          ? data.resellerBookingCode.value
          : this.resellerBookingCode,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      taxLabel: data.taxLabel.present ? data.taxLabel.value : this.taxLabel,
      taxBasisPoints: data.taxBasisPoints.present ? data.taxBasisPoints.value : this.taxBasisPoints,
      subtotalMinor: data.subtotalMinor.present ? data.subtotalMinor.value : this.subtotalMinor,
      discountMode: data.discountMode.present ? data.discountMode.value : this.discountMode,
      discountMinor: data.discountMinor.present ? data.discountMinor.value : this.discountMinor,
      netTaxableMinor: data.netTaxableMinor.present
          ? data.netTaxableMinor.value
          : this.netTaxableMinor,
      taxMinor: data.taxMinor.present ? data.taxMinor.value : this.taxMinor,
      cashRoundingMinor: data.cashRoundingMinor.present
          ? data.cashRoundingMinor.value
          : this.cashRoundingMinor,
      mdrMinor: data.mdrMinor.present ? data.mdrMinor.value : this.mdrMinor,
      depositPaidMinor: data.depositPaidMinor.present
          ? data.depositPaidMinor.value
          : this.depositPaidMinor,
      totalMinor: data.totalMinor.present ? data.totalMinor.value : this.totalMinor,
      refundableRemainingMinor: data.refundableRemainingMinor.present
          ? data.refundableRemainingMinor.value
          : this.refundableRemainingMinor,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      createdAtServerMs: data.createdAtServerMs.present
          ? data.createdAtServerMs.value
          : this.createdAtServerMs,
      updatedAtServerMs: data.updatedAtServerMs.present
          ? data.updatedAtServerMs.value
          : this.updatedAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrderRow(')
          ..write('id: $id, ')
          ..write('receiptNumber: $receiptNumber, ')
          ..write('shiftId: $shiftId, ')
          ..write('resellerId: $resellerId, ')
          ..write('operatorId: $operatorId, ')
          ..write('note: $note, ')
          ..write('heldCouponJson: $heldCouponJson, ')
          ..write('heldBookingJson: $heldBookingJson, ')
          ..write('resellerBookingJson: $resellerBookingJson, ')
          ..write('resellerBookingCode: $resellerBookingCode, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('taxLabel: $taxLabel, ')
          ..write('taxBasisPoints: $taxBasisPoints, ')
          ..write('subtotalMinor: $subtotalMinor, ')
          ..write('discountMode: $discountMode, ')
          ..write('discountMinor: $discountMinor, ')
          ..write('netTaxableMinor: $netTaxableMinor, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('cashRoundingMinor: $cashRoundingMinor, ')
          ..write('mdrMinor: $mdrMinor, ')
          ..write('depositPaidMinor: $depositPaidMinor, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('refundableRemainingMinor: $refundableRemainingMinor, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('updatedAtServerMs: $updatedAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    receiptNumber,
    shiftId,
    resellerId,
    operatorId,
    note,
    heldCouponJson,
    heldBookingJson,
    resellerBookingJson,
    resellerBookingCode,
    currencyCode,
    taxLabel,
    taxBasisPoints,
    subtotalMinor,
    discountMode,
    discountMinor,
    netTaxableMinor,
    taxMinor,
    cashRoundingMinor,
    mdrMinor,
    depositPaidMinor,
    totalMinor,
    refundableRemainingMinor,
    status,
    version,
    createdAtServerMs,
    updatedAtServerMs,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrderRow &&
          other.id == this.id &&
          other.receiptNumber == this.receiptNumber &&
          other.shiftId == this.shiftId &&
          other.resellerId == this.resellerId &&
          other.operatorId == this.operatorId &&
          other.note == this.note &&
          other.heldCouponJson == this.heldCouponJson &&
          other.heldBookingJson == this.heldBookingJson &&
          other.resellerBookingJson == this.resellerBookingJson &&
          other.resellerBookingCode == this.resellerBookingCode &&
          other.currencyCode == this.currencyCode &&
          other.taxLabel == this.taxLabel &&
          other.taxBasisPoints == this.taxBasisPoints &&
          other.subtotalMinor == this.subtotalMinor &&
          other.discountMode == this.discountMode &&
          other.discountMinor == this.discountMinor &&
          other.netTaxableMinor == this.netTaxableMinor &&
          other.taxMinor == this.taxMinor &&
          other.cashRoundingMinor == this.cashRoundingMinor &&
          other.mdrMinor == this.mdrMinor &&
          other.depositPaidMinor == this.depositPaidMinor &&
          other.totalMinor == this.totalMinor &&
          other.refundableRemainingMinor == this.refundableRemainingMinor &&
          other.status == this.status &&
          other.version == this.version &&
          other.createdAtServerMs == this.createdAtServerMs &&
          other.updatedAtServerMs == this.updatedAtServerMs);
}

class OrdersCompanion extends UpdateCompanion<OrderRow> {
  final Value<String> id;
  final Value<String> receiptNumber;
  final Value<String?> shiftId;
  final Value<String?> resellerId;
  final Value<String> operatorId;
  final Value<String?> note;
  final Value<String?> heldCouponJson;
  final Value<String?> heldBookingJson;
  final Value<String?> resellerBookingJson;
  final Value<String?> resellerBookingCode;
  final Value<String> currencyCode;
  final Value<String> taxLabel;
  final Value<int> taxBasisPoints;
  final Value<int> subtotalMinor;
  final Value<DiscountMode> discountMode;
  final Value<int> discountMinor;
  final Value<int> netTaxableMinor;
  final Value<int> taxMinor;
  final Value<int> cashRoundingMinor;
  final Value<int> mdrMinor;
  final Value<int?> depositPaidMinor;
  final Value<int> totalMinor;
  final Value<int> refundableRemainingMinor;
  final Value<OrderStatus> status;
  final Value<int> version;
  final Value<int> createdAtServerMs;
  final Value<int> updatedAtServerMs;
  final Value<int> rowid;
  const OrdersCompanion({
    this.id = const Value.absent(),
    this.receiptNumber = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.resellerId = const Value.absent(),
    this.operatorId = const Value.absent(),
    this.note = const Value.absent(),
    this.heldCouponJson = const Value.absent(),
    this.heldBookingJson = const Value.absent(),
    this.resellerBookingJson = const Value.absent(),
    this.resellerBookingCode = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.taxLabel = const Value.absent(),
    this.taxBasisPoints = const Value.absent(),
    this.subtotalMinor = const Value.absent(),
    this.discountMode = const Value.absent(),
    this.discountMinor = const Value.absent(),
    this.netTaxableMinor = const Value.absent(),
    this.taxMinor = const Value.absent(),
    this.cashRoundingMinor = const Value.absent(),
    this.mdrMinor = const Value.absent(),
    this.depositPaidMinor = const Value.absent(),
    this.totalMinor = const Value.absent(),
    this.refundableRemainingMinor = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAtServerMs = const Value.absent(),
    this.updatedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrdersCompanion.insert({
    required String id,
    required String receiptNumber,
    this.shiftId = const Value.absent(),
    this.resellerId = const Value.absent(),
    required String operatorId,
    this.note = const Value.absent(),
    this.heldCouponJson = const Value.absent(),
    this.heldBookingJson = const Value.absent(),
    this.resellerBookingJson = const Value.absent(),
    this.resellerBookingCode = const Value.absent(),
    required String currencyCode,
    required String taxLabel,
    required int taxBasisPoints,
    required int subtotalMinor,
    required DiscountMode discountMode,
    required int discountMinor,
    required int netTaxableMinor,
    required int taxMinor,
    required int cashRoundingMinor,
    required int mdrMinor,
    this.depositPaidMinor = const Value.absent(),
    required int totalMinor,
    required int refundableRemainingMinor,
    required OrderStatus status,
    this.version = const Value.absent(),
    required int createdAtServerMs,
    required int updatedAtServerMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       receiptNumber = Value(receiptNumber),
       operatorId = Value(operatorId),
       currencyCode = Value(currencyCode),
       taxLabel = Value(taxLabel),
       taxBasisPoints = Value(taxBasisPoints),
       subtotalMinor = Value(subtotalMinor),
       discountMode = Value(discountMode),
       discountMinor = Value(discountMinor),
       netTaxableMinor = Value(netTaxableMinor),
       taxMinor = Value(taxMinor),
       cashRoundingMinor = Value(cashRoundingMinor),
       mdrMinor = Value(mdrMinor),
       totalMinor = Value(totalMinor),
       refundableRemainingMinor = Value(refundableRemainingMinor),
       status = Value(status),
       createdAtServerMs = Value(createdAtServerMs),
       updatedAtServerMs = Value(updatedAtServerMs);
  static Insertable<OrderRow> custom({
    Expression<String>? id,
    Expression<String>? receiptNumber,
    Expression<String>? shiftId,
    Expression<String>? resellerId,
    Expression<String>? operatorId,
    Expression<String>? note,
    Expression<String>? heldCouponJson,
    Expression<String>? heldBookingJson,
    Expression<String>? resellerBookingJson,
    Expression<String>? resellerBookingCode,
    Expression<String>? currencyCode,
    Expression<String>? taxLabel,
    Expression<int>? taxBasisPoints,
    Expression<int>? subtotalMinor,
    Expression<String>? discountMode,
    Expression<int>? discountMinor,
    Expression<int>? netTaxableMinor,
    Expression<int>? taxMinor,
    Expression<int>? cashRoundingMinor,
    Expression<int>? mdrMinor,
    Expression<int>? depositPaidMinor,
    Expression<int>? totalMinor,
    Expression<int>? refundableRemainingMinor,
    Expression<String>? status,
    Expression<int>? version,
    Expression<int>? createdAtServerMs,
    Expression<int>? updatedAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (receiptNumber != null) 'receipt_number': receiptNumber,
      if (shiftId != null) 'shift_id': shiftId,
      if (resellerId != null) 'reseller_id': resellerId,
      if (operatorId != null) 'operator_id': operatorId,
      if (note != null) 'note': note,
      if (heldCouponJson != null) 'held_coupon_json': heldCouponJson,
      if (heldBookingJson != null) 'held_booking_json': heldBookingJson,
      if (resellerBookingJson != null) 'reseller_booking_json': resellerBookingJson,
      if (resellerBookingCode != null) 'reseller_booking_code': resellerBookingCode,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (taxLabel != null) 'tax_label': taxLabel,
      if (taxBasisPoints != null) 'tax_basis_points': taxBasisPoints,
      if (subtotalMinor != null) 'subtotal_minor': subtotalMinor,
      if (discountMode != null) 'discount_mode': discountMode,
      if (discountMinor != null) 'discount_minor': discountMinor,
      if (netTaxableMinor != null) 'net_taxable_minor': netTaxableMinor,
      if (taxMinor != null) 'tax_minor': taxMinor,
      if (cashRoundingMinor != null) 'cash_rounding_minor': cashRoundingMinor,
      if (mdrMinor != null) 'mdr_minor': mdrMinor,
      if (depositPaidMinor != null) 'deposit_paid_minor': depositPaidMinor,
      if (totalMinor != null) 'total_minor': totalMinor,
      if (refundableRemainingMinor != null) 'refundable_remaining_minor': refundableRemainingMinor,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (createdAtServerMs != null) 'created_at_server_ms': createdAtServerMs,
      if (updatedAtServerMs != null) 'updated_at_server_ms': updatedAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrdersCompanion copyWith({
    Value<String>? id,
    Value<String>? receiptNumber,
    Value<String?>? shiftId,
    Value<String?>? resellerId,
    Value<String>? operatorId,
    Value<String?>? note,
    Value<String?>? heldCouponJson,
    Value<String?>? heldBookingJson,
    Value<String?>? resellerBookingJson,
    Value<String?>? resellerBookingCode,
    Value<String>? currencyCode,
    Value<String>? taxLabel,
    Value<int>? taxBasisPoints,
    Value<int>? subtotalMinor,
    Value<DiscountMode>? discountMode,
    Value<int>? discountMinor,
    Value<int>? netTaxableMinor,
    Value<int>? taxMinor,
    Value<int>? cashRoundingMinor,
    Value<int>? mdrMinor,
    Value<int?>? depositPaidMinor,
    Value<int>? totalMinor,
    Value<int>? refundableRemainingMinor,
    Value<OrderStatus>? status,
    Value<int>? version,
    Value<int>? createdAtServerMs,
    Value<int>? updatedAtServerMs,
    Value<int>? rowid,
  }) {
    return OrdersCompanion(
      id: id ?? this.id,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      shiftId: shiftId ?? this.shiftId,
      resellerId: resellerId ?? this.resellerId,
      operatorId: operatorId ?? this.operatorId,
      note: note ?? this.note,
      heldCouponJson: heldCouponJson ?? this.heldCouponJson,
      heldBookingJson: heldBookingJson ?? this.heldBookingJson,
      resellerBookingJson: resellerBookingJson ?? this.resellerBookingJson,
      resellerBookingCode: resellerBookingCode ?? this.resellerBookingCode,
      currencyCode: currencyCode ?? this.currencyCode,
      taxLabel: taxLabel ?? this.taxLabel,
      taxBasisPoints: taxBasisPoints ?? this.taxBasisPoints,
      subtotalMinor: subtotalMinor ?? this.subtotalMinor,
      discountMode: discountMode ?? this.discountMode,
      discountMinor: discountMinor ?? this.discountMinor,
      netTaxableMinor: netTaxableMinor ?? this.netTaxableMinor,
      taxMinor: taxMinor ?? this.taxMinor,
      cashRoundingMinor: cashRoundingMinor ?? this.cashRoundingMinor,
      mdrMinor: mdrMinor ?? this.mdrMinor,
      depositPaidMinor: depositPaidMinor ?? this.depositPaidMinor,
      totalMinor: totalMinor ?? this.totalMinor,
      refundableRemainingMinor: refundableRemainingMinor ?? this.refundableRemainingMinor,
      status: status ?? this.status,
      version: version ?? this.version,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      updatedAtServerMs: updatedAtServerMs ?? this.updatedAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (receiptNumber.present) {
      map['receipt_number'] = Variable<String>(receiptNumber.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<String>(shiftId.value);
    }
    if (resellerId.present) {
      map['reseller_id'] = Variable<String>(resellerId.value);
    }
    if (operatorId.present) {
      map['operator_id'] = Variable<String>(operatorId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (heldCouponJson.present) {
      map['held_coupon_json'] = Variable<String>(heldCouponJson.value);
    }
    if (heldBookingJson.present) {
      map['held_booking_json'] = Variable<String>(heldBookingJson.value);
    }
    if (resellerBookingJson.present) {
      map['reseller_booking_json'] = Variable<String>(resellerBookingJson.value);
    }
    if (resellerBookingCode.present) {
      map['reseller_booking_code'] = Variable<String>(resellerBookingCode.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (taxLabel.present) {
      map['tax_label'] = Variable<String>(taxLabel.value);
    }
    if (taxBasisPoints.present) {
      map['tax_basis_points'] = Variable<int>(taxBasisPoints.value);
    }
    if (subtotalMinor.present) {
      map['subtotal_minor'] = Variable<int>(subtotalMinor.value);
    }
    if (discountMode.present) {
      map['discount_mode'] = Variable<String>(
        $OrdersTable.$converterdiscountMode.toSql(discountMode.value),
      );
    }
    if (discountMinor.present) {
      map['discount_minor'] = Variable<int>(discountMinor.value);
    }
    if (netTaxableMinor.present) {
      map['net_taxable_minor'] = Variable<int>(netTaxableMinor.value);
    }
    if (taxMinor.present) {
      map['tax_minor'] = Variable<int>(taxMinor.value);
    }
    if (cashRoundingMinor.present) {
      map['cash_rounding_minor'] = Variable<int>(cashRoundingMinor.value);
    }
    if (mdrMinor.present) {
      map['mdr_minor'] = Variable<int>(mdrMinor.value);
    }
    if (depositPaidMinor.present) {
      map['deposit_paid_minor'] = Variable<int>(depositPaidMinor.value);
    }
    if (totalMinor.present) {
      map['total_minor'] = Variable<int>(totalMinor.value);
    }
    if (refundableRemainingMinor.present) {
      map['refundable_remaining_minor'] = Variable<int>(refundableRemainingMinor.value);
    }
    if (status.present) {
      map['status'] = Variable<String>($OrdersTable.$converterstatus.toSql(status.value));
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAtServerMs.present) {
      map['created_at_server_ms'] = Variable<int>(createdAtServerMs.value);
    }
    if (updatedAtServerMs.present) {
      map['updated_at_server_ms'] = Variable<int>(updatedAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrdersCompanion(')
          ..write('id: $id, ')
          ..write('receiptNumber: $receiptNumber, ')
          ..write('shiftId: $shiftId, ')
          ..write('resellerId: $resellerId, ')
          ..write('operatorId: $operatorId, ')
          ..write('note: $note, ')
          ..write('heldCouponJson: $heldCouponJson, ')
          ..write('heldBookingJson: $heldBookingJson, ')
          ..write('resellerBookingJson: $resellerBookingJson, ')
          ..write('resellerBookingCode: $resellerBookingCode, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('taxLabel: $taxLabel, ')
          ..write('taxBasisPoints: $taxBasisPoints, ')
          ..write('subtotalMinor: $subtotalMinor, ')
          ..write('discountMode: $discountMode, ')
          ..write('discountMinor: $discountMinor, ')
          ..write('netTaxableMinor: $netTaxableMinor, ')
          ..write('taxMinor: $taxMinor, ')
          ..write('cashRoundingMinor: $cashRoundingMinor, ')
          ..write('mdrMinor: $mdrMinor, ')
          ..write('depositPaidMinor: $depositPaidMinor, ')
          ..write('totalMinor: $totalMinor, ')
          ..write('refundableRemainingMinor: $refundableRemainingMinor, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('updatedAtServerMs: $updatedAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OrderLineItemsTable extends OrderLineItems
    with TableInfo<$OrderLineItemsTable, OrderLineItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OrderLineItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta('orderId');
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _catalogItemIdMeta = const VerificationMeta('catalogItemId');
  @override
  late final GeneratedColumn<String> catalogItemId = GeneratedColumn<String>(
    'catalog_item_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES catalog_items (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _unitPriceMinorMeta = const VerificationMeta('unitPriceMinor');
  @override
  late final GeneratedColumn<int> unitPriceMinor = GeneratedColumn<int>(
    'unit_price_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lineTotalMinorMeta = const VerificationMeta('lineTotalMinor');
  @override
  late final GeneratedColumn<int> lineTotalMinor = GeneratedColumn<int>(
    'line_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customNoteMeta = const VerificationMeta('customNote');
  @override
  late final GeneratedColumn<String> customNote = GeneratedColumn<String>(
    'custom_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orderId,
    catalogItemId,
    sku,
    name,
    currencyCode,
    unitPriceMinor,
    quantity,
    lineTotalMinor,
    customNote,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'order_line_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<OrderLineItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(_orderIdMeta, orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta));
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('catalog_item_id')) {
      context.handle(
        _catalogItemIdMeta,
        catalogItemId.isAcceptableOrUnknown(data['catalog_item_id']!, _catalogItemIdMeta),
      );
    }
    if (data.containsKey('sku')) {
      context.handle(_skuMeta, sku.isAcceptableOrUnknown(data['sku']!, _skuMeta));
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('unit_price_minor')) {
      context.handle(
        _unitPriceMinorMeta,
        unitPriceMinor.isAcceptableOrUnknown(data['unit_price_minor']!, _unitPriceMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_unitPriceMinorMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('line_total_minor')) {
      context.handle(
        _lineTotalMinorMeta,
        lineTotalMinor.isAcceptableOrUnknown(data['line_total_minor']!, _lineTotalMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_lineTotalMinorMeta);
    }
    if (data.containsKey('custom_note')) {
      context.handle(
        _customNoteMeta,
        customNote.isAcceptableOrUnknown(data['custom_note']!, _customNoteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OrderLineItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OrderLineItemRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      catalogItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_item_id'],
      ),
      sku: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}sku'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      unitPriceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_price_minor'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quantity'],
      )!,
      lineTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_total_minor'],
      )!,
      customNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_note'],
      ),
    );
  }

  @override
  $OrderLineItemsTable createAlias(String alias) {
    return $OrderLineItemsTable(attachedDatabase, alias);
  }
}

class OrderLineItemRow extends DataClass implements Insertable<OrderLineItemRow> {
  final String id;
  final String orderId;
  final String? catalogItemId;
  final String sku;
  final String name;
  final String currencyCode;
  final int unitPriceMinor;
  final int quantity;
  final int lineTotalMinor;
  final String? customNote;
  const OrderLineItemRow({
    required this.id,
    required this.orderId,
    this.catalogItemId,
    required this.sku,
    required this.name,
    required this.currencyCode,
    required this.unitPriceMinor,
    required this.quantity,
    required this.lineTotalMinor,
    this.customNote,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['order_id'] = Variable<String>(orderId);
    if (!nullToAbsent || catalogItemId != null) {
      map['catalog_item_id'] = Variable<String>(catalogItemId);
    }
    map['sku'] = Variable<String>(sku);
    map['name'] = Variable<String>(name);
    map['currency_code'] = Variable<String>(currencyCode);
    map['unit_price_minor'] = Variable<int>(unitPriceMinor);
    map['quantity'] = Variable<int>(quantity);
    map['line_total_minor'] = Variable<int>(lineTotalMinor);
    if (!nullToAbsent || customNote != null) {
      map['custom_note'] = Variable<String>(customNote);
    }
    return map;
  }

  OrderLineItemsCompanion toCompanion(bool nullToAbsent) {
    return OrderLineItemsCompanion(
      id: Value(id),
      orderId: Value(orderId),
      catalogItemId: catalogItemId == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogItemId),
      sku: Value(sku),
      name: Value(name),
      currencyCode: Value(currencyCode),
      unitPriceMinor: Value(unitPriceMinor),
      quantity: Value(quantity),
      lineTotalMinor: Value(lineTotalMinor),
      customNote: customNote == null && nullToAbsent ? const Value.absent() : Value(customNote),
    );
  }

  factory OrderLineItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OrderLineItemRow(
      id: serializer.fromJson<String>(json['id']),
      orderId: serializer.fromJson<String>(json['orderId']),
      catalogItemId: serializer.fromJson<String?>(json['catalogItemId']),
      sku: serializer.fromJson<String>(json['sku']),
      name: serializer.fromJson<String>(json['name']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      unitPriceMinor: serializer.fromJson<int>(json['unitPriceMinor']),
      quantity: serializer.fromJson<int>(json['quantity']),
      lineTotalMinor: serializer.fromJson<int>(json['lineTotalMinor']),
      customNote: serializer.fromJson<String?>(json['customNote']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orderId': serializer.toJson<String>(orderId),
      'catalogItemId': serializer.toJson<String?>(catalogItemId),
      'sku': serializer.toJson<String>(sku),
      'name': serializer.toJson<String>(name),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'unitPriceMinor': serializer.toJson<int>(unitPriceMinor),
      'quantity': serializer.toJson<int>(quantity),
      'lineTotalMinor': serializer.toJson<int>(lineTotalMinor),
      'customNote': serializer.toJson<String?>(customNote),
    };
  }

  OrderLineItemRow copyWith({
    String? id,
    String? orderId,
    Value<String?> catalogItemId = const Value.absent(),
    String? sku,
    String? name,
    String? currencyCode,
    int? unitPriceMinor,
    int? quantity,
    int? lineTotalMinor,
    Value<String?> customNote = const Value.absent(),
  }) => OrderLineItemRow(
    id: id ?? this.id,
    orderId: orderId ?? this.orderId,
    catalogItemId: catalogItemId.present ? catalogItemId.value : this.catalogItemId,
    sku: sku ?? this.sku,
    name: name ?? this.name,
    currencyCode: currencyCode ?? this.currencyCode,
    unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
    quantity: quantity ?? this.quantity,
    lineTotalMinor: lineTotalMinor ?? this.lineTotalMinor,
    customNote: customNote.present ? customNote.value : this.customNote,
  );
  OrderLineItemRow copyWithCompanion(OrderLineItemsCompanion data) {
    return OrderLineItemRow(
      id: data.id.present ? data.id.value : this.id,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      catalogItemId: data.catalogItemId.present ? data.catalogItemId.value : this.catalogItemId,
      sku: data.sku.present ? data.sku.value : this.sku,
      name: data.name.present ? data.name.value : this.name,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      unitPriceMinor: data.unitPriceMinor.present ? data.unitPriceMinor.value : this.unitPriceMinor,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      lineTotalMinor: data.lineTotalMinor.present ? data.lineTotalMinor.value : this.lineTotalMinor,
      customNote: data.customNote.present ? data.customNote.value : this.customNote,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OrderLineItemRow(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('catalogItemId: $catalogItemId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('quantity: $quantity, ')
          ..write('lineTotalMinor: $lineTotalMinor, ')
          ..write('customNote: $customNote')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orderId,
    catalogItemId,
    sku,
    name,
    currencyCode,
    unitPriceMinor,
    quantity,
    lineTotalMinor,
    customNote,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OrderLineItemRow &&
          other.id == this.id &&
          other.orderId == this.orderId &&
          other.catalogItemId == this.catalogItemId &&
          other.sku == this.sku &&
          other.name == this.name &&
          other.currencyCode == this.currencyCode &&
          other.unitPriceMinor == this.unitPriceMinor &&
          other.quantity == this.quantity &&
          other.lineTotalMinor == this.lineTotalMinor &&
          other.customNote == this.customNote);
}

class OrderLineItemsCompanion extends UpdateCompanion<OrderLineItemRow> {
  final Value<String> id;
  final Value<String> orderId;
  final Value<String?> catalogItemId;
  final Value<String> sku;
  final Value<String> name;
  final Value<String> currencyCode;
  final Value<int> unitPriceMinor;
  final Value<int> quantity;
  final Value<int> lineTotalMinor;
  final Value<String?> customNote;
  final Value<int> rowid;
  const OrderLineItemsCompanion({
    this.id = const Value.absent(),
    this.orderId = const Value.absent(),
    this.catalogItemId = const Value.absent(),
    this.sku = const Value.absent(),
    this.name = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.unitPriceMinor = const Value.absent(),
    this.quantity = const Value.absent(),
    this.lineTotalMinor = const Value.absent(),
    this.customNote = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OrderLineItemsCompanion.insert({
    required String id,
    required String orderId,
    this.catalogItemId = const Value.absent(),
    required String sku,
    required String name,
    required String currencyCode,
    required int unitPriceMinor,
    required int quantity,
    required int lineTotalMinor,
    this.customNote = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orderId = Value(orderId),
       sku = Value(sku),
       name = Value(name),
       currencyCode = Value(currencyCode),
       unitPriceMinor = Value(unitPriceMinor),
       quantity = Value(quantity),
       lineTotalMinor = Value(lineTotalMinor);
  static Insertable<OrderLineItemRow> custom({
    Expression<String>? id,
    Expression<String>? orderId,
    Expression<String>? catalogItemId,
    Expression<String>? sku,
    Expression<String>? name,
    Expression<String>? currencyCode,
    Expression<int>? unitPriceMinor,
    Expression<int>? quantity,
    Expression<int>? lineTotalMinor,
    Expression<String>? customNote,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      if (catalogItemId != null) 'catalog_item_id': catalogItemId,
      if (sku != null) 'sku': sku,
      if (name != null) 'name': name,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (unitPriceMinor != null) 'unit_price_minor': unitPriceMinor,
      if (quantity != null) 'quantity': quantity,
      if (lineTotalMinor != null) 'line_total_minor': lineTotalMinor,
      if (customNote != null) 'custom_note': customNote,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OrderLineItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? orderId,
    Value<String?>? catalogItemId,
    Value<String>? sku,
    Value<String>? name,
    Value<String>? currencyCode,
    Value<int>? unitPriceMinor,
    Value<int>? quantity,
    Value<int>? lineTotalMinor,
    Value<String?>? customNote,
    Value<int>? rowid,
  }) {
    return OrderLineItemsCompanion(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      catalogItemId: catalogItemId ?? this.catalogItemId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      currencyCode: currencyCode ?? this.currencyCode,
      unitPriceMinor: unitPriceMinor ?? this.unitPriceMinor,
      quantity: quantity ?? this.quantity,
      lineTotalMinor: lineTotalMinor ?? this.lineTotalMinor,
      customNote: customNote ?? this.customNote,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (catalogItemId.present) {
      map['catalog_item_id'] = Variable<String>(catalogItemId.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (unitPriceMinor.present) {
      map['unit_price_minor'] = Variable<int>(unitPriceMinor.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (lineTotalMinor.present) {
      map['line_total_minor'] = Variable<int>(lineTotalMinor.value);
    }
    if (customNote.present) {
      map['custom_note'] = Variable<String>(customNote.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OrderLineItemsCompanion(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('catalogItemId: $catalogItemId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('unitPriceMinor: $unitPriceMinor, ')
          ..write('quantity: $quantity, ')
          ..write('lineTotalMinor: $lineTotalMinor, ')
          ..write('customNote: $customNote, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PaymentLegsTable extends PaymentLegs with TableInfo<$PaymentLegsTable, PaymentLegRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PaymentLegsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta('orderId');
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _legIndexMeta = const VerificationMeta('legIndex');
  @override
  late final GeneratedColumn<int> legIndex = GeneratedColumn<int>(
    'leg_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta('idempotencyKey');
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  @override
  late final GeneratedColumnWithTypeConverter<TenderType, String> tenderType =
      GeneratedColumn<String>(
        'tender_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TenderType>($PaymentLegsTable.$convertertenderType);
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cashTenderedMinorMeta = const VerificationMeta(
    'cashTenderedMinor',
  );
  @override
  late final GeneratedColumn<int> cashTenderedMinor = GeneratedColumn<int>(
    'cash_tendered_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cashChangeMinorMeta = const VerificationMeta('cashChangeMinor');
  @override
  late final GeneratedColumn<int> cashChangeMinor = GeneratedColumn<int>(
    'cash_change_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PaymentLegState, String> fsmState =
      GeneratedColumn<String>(
        'fsm_state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PaymentLegState>($PaymentLegsTable.$converterfsmState);
  static const VerificationMeta _fsmRankMeta = const VerificationMeta('fsmRank');
  @override
  late final GeneratedColumn<int> fsmRank = GeneratedColumn<int>(
    'fsm_rank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverEventSeqMeta = const VerificationMeta('serverEventSeq');
  @override
  late final GeneratedColumn<int> serverEventSeq = GeneratedColumn<int>(
    'server_event_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(0),
  );
  static const VerificationMeta _edcReferenceMeta = const VerificationMeta('edcReference');
  @override
  late final GeneratedColumn<String> edcReference = GeneratedColumn<String>(
    'edc_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _approvalCodeMeta = const VerificationMeta('approvalCode');
  @override
  late final GeneratedColumn<String> approvalCode = GeneratedColumn<String>(
    'approval_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maskedPanMeta = const VerificationMeta('maskedPan');
  @override
  late final GeneratedColumn<String> maskedPan = GeneratedColumn<String>(
    'masked_pan',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cardTokenHashMeta = const VerificationMeta('cardTokenHash');
  @override
  late final GeneratedColumn<String> cardTokenHash = GeneratedColumn<String>(
    'card_token_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gatewayIntentIdMeta = const VerificationMeta('gatewayIntentId');
  @override
  late final GeneratedColumn<String> gatewayIntentId = GeneratedColumn<String>(
    'gateway_intent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta('batchId');
  @override
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _printCountMeta = const VerificationMeta('printCount');
  @override
  late final GeneratedColumn<int> printCount = GeneratedColumn<int>(
    'print_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(0),
  );
  static const VerificationMeta _expiresAtMonotonicMsMeta = const VerificationMeta(
    'expiresAtMonotonicMs',
  );
  @override
  late final GeneratedColumn<int> expiresAtMonotonicMs = GeneratedColumn<int>(
    'expires_at_monotonic_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtServerMsMeta = const VerificationMeta(
    'createdAtServerMs',
  );
  @override
  late final GeneratedColumn<int> createdAtServerMs = GeneratedColumn<int>(
    'created_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtServerMsMeta = const VerificationMeta(
    'updatedAtServerMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtServerMs = GeneratedColumn<int>(
    'updated_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orderId,
    legIndex,
    idempotencyKey,
    tenderType,
    currencyCode,
    amountMinor,
    cashTenderedMinor,
    cashChangeMinor,
    fsmState,
    fsmRank,
    serverEventSeq,
    edcReference,
    approvalCode,
    maskedPan,
    cardTokenHash,
    gatewayIntentId,
    batchId,
    printCount,
    expiresAtMonotonicMs,
    createdAtServerMs,
    updatedAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payment_legs';
  @override
  VerificationContext validateIntegrity(
    Insertable<PaymentLegRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(_orderIdMeta, orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta));
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('leg_index')) {
      context.handle(
        _legIndexMeta,
        legIndex.isAcceptableOrUnknown(data['leg_index']!, _legIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_legIndexMeta);
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(data['idempotency_key']!, _idempotencyKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(data['amount_minor']!, _amountMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('cash_tendered_minor')) {
      context.handle(
        _cashTenderedMinorMeta,
        cashTenderedMinor.isAcceptableOrUnknown(
          data['cash_tendered_minor']!,
          _cashTenderedMinorMeta,
        ),
      );
    }
    if (data.containsKey('cash_change_minor')) {
      context.handle(
        _cashChangeMinorMeta,
        cashChangeMinor.isAcceptableOrUnknown(data['cash_change_minor']!, _cashChangeMinorMeta),
      );
    }
    if (data.containsKey('fsm_rank')) {
      context.handle(_fsmRankMeta, fsmRank.isAcceptableOrUnknown(data['fsm_rank']!, _fsmRankMeta));
    } else if (isInserting) {
      context.missing(_fsmRankMeta);
    }
    if (data.containsKey('server_event_seq')) {
      context.handle(
        _serverEventSeqMeta,
        serverEventSeq.isAcceptableOrUnknown(data['server_event_seq']!, _serverEventSeqMeta),
      );
    }
    if (data.containsKey('edc_reference')) {
      context.handle(
        _edcReferenceMeta,
        edcReference.isAcceptableOrUnknown(data['edc_reference']!, _edcReferenceMeta),
      );
    }
    if (data.containsKey('approval_code')) {
      context.handle(
        _approvalCodeMeta,
        approvalCode.isAcceptableOrUnknown(data['approval_code']!, _approvalCodeMeta),
      );
    }
    if (data.containsKey('masked_pan')) {
      context.handle(
        _maskedPanMeta,
        maskedPan.isAcceptableOrUnknown(data['masked_pan']!, _maskedPanMeta),
      );
    }
    if (data.containsKey('card_token_hash')) {
      context.handle(
        _cardTokenHashMeta,
        cardTokenHash.isAcceptableOrUnknown(data['card_token_hash']!, _cardTokenHashMeta),
      );
    }
    if (data.containsKey('gateway_intent_id')) {
      context.handle(
        _gatewayIntentIdMeta,
        gatewayIntentId.isAcceptableOrUnknown(data['gateway_intent_id']!, _gatewayIntentIdMeta),
      );
    }
    if (data.containsKey('batch_id')) {
      context.handle(_batchIdMeta, batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta));
    }
    if (data.containsKey('print_count')) {
      context.handle(
        _printCountMeta,
        printCount.isAcceptableOrUnknown(data['print_count']!, _printCountMeta),
      );
    }
    if (data.containsKey('expires_at_monotonic_ms')) {
      context.handle(
        _expiresAtMonotonicMsMeta,
        expiresAtMonotonicMs.isAcceptableOrUnknown(
          data['expires_at_monotonic_ms']!,
          _expiresAtMonotonicMsMeta,
        ),
      );
    }
    if (data.containsKey('created_at_server_ms')) {
      context.handle(
        _createdAtServerMsMeta,
        createdAtServerMs.isAcceptableOrUnknown(
          data['created_at_server_ms']!,
          _createdAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtServerMsMeta);
    }
    if (data.containsKey('updated_at_server_ms')) {
      context.handle(
        _updatedAtServerMsMeta,
        updatedAtServerMs.isAcceptableOrUnknown(
          data['updated_at_server_ms']!,
          _updatedAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtServerMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PaymentLegRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PaymentLegRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      legIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}leg_index'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      tenderType: $PaymentLegsTable.$convertertenderType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tender_type'],
        )!,
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      cashTenderedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_tendered_minor'],
      ),
      cashChangeMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_change_minor'],
      ),
      fsmState: $PaymentLegsTable.$converterfsmState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}fsm_state'],
        )!,
      ),
      fsmRank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fsm_rank'],
      )!,
      serverEventSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_event_seq'],
      )!,
      edcReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edc_reference'],
      ),
      approvalCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}approval_code'],
      ),
      maskedPan: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}masked_pan'],
      ),
      cardTokenHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_token_hash'],
      ),
      gatewayIntentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gateway_intent_id'],
      ),
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      ),
      printCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}print_count'],
      )!,
      expiresAtMonotonicMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_monotonic_ms'],
      ),
      createdAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_server_ms'],
      )!,
      updatedAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_server_ms'],
      )!,
    );
  }

  @override
  $PaymentLegsTable createAlias(String alias) {
    return $PaymentLegsTable(attachedDatabase, alias);
  }

  static TypeConverter<TenderType, String> $convertertenderType = tenderTypeConverter;
  static TypeConverter<PaymentLegState, String> $converterfsmState = paymentLegStateConverter;
}

class PaymentLegRow extends DataClass implements Insertable<PaymentLegRow> {
  final String id;
  final String orderId;
  final int legIndex;
  final String idempotencyKey;
  final TenderType tenderType;
  final String currencyCode;
  final int amountMinor;
  final int? cashTenderedMinor;
  final int? cashChangeMinor;
  final PaymentLegState fsmState;
  final int fsmRank;
  final int serverEventSeq;
  final String? edcReference;
  final String? approvalCode;
  final String? maskedPan;
  final String? cardTokenHash;
  final String? gatewayIntentId;
  final String? batchId;
  final int printCount;
  final int? expiresAtMonotonicMs;
  final int createdAtServerMs;
  final int updatedAtServerMs;
  const PaymentLegRow({
    required this.id,
    required this.orderId,
    required this.legIndex,
    required this.idempotencyKey,
    required this.tenderType,
    required this.currencyCode,
    required this.amountMinor,
    this.cashTenderedMinor,
    this.cashChangeMinor,
    required this.fsmState,
    required this.fsmRank,
    required this.serverEventSeq,
    this.edcReference,
    this.approvalCode,
    this.maskedPan,
    this.cardTokenHash,
    this.gatewayIntentId,
    this.batchId,
    required this.printCount,
    this.expiresAtMonotonicMs,
    required this.createdAtServerMs,
    required this.updatedAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['order_id'] = Variable<String>(orderId);
    map['leg_index'] = Variable<int>(legIndex);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    {
      map['tender_type'] = Variable<String>(
        $PaymentLegsTable.$convertertenderType.toSql(tenderType),
      );
    }
    map['currency_code'] = Variable<String>(currencyCode);
    map['amount_minor'] = Variable<int>(amountMinor);
    if (!nullToAbsent || cashTenderedMinor != null) {
      map['cash_tendered_minor'] = Variable<int>(cashTenderedMinor);
    }
    if (!nullToAbsent || cashChangeMinor != null) {
      map['cash_change_minor'] = Variable<int>(cashChangeMinor);
    }
    {
      map['fsm_state'] = Variable<String>($PaymentLegsTable.$converterfsmState.toSql(fsmState));
    }
    map['fsm_rank'] = Variable<int>(fsmRank);
    map['server_event_seq'] = Variable<int>(serverEventSeq);
    if (!nullToAbsent || edcReference != null) {
      map['edc_reference'] = Variable<String>(edcReference);
    }
    if (!nullToAbsent || approvalCode != null) {
      map['approval_code'] = Variable<String>(approvalCode);
    }
    if (!nullToAbsent || maskedPan != null) {
      map['masked_pan'] = Variable<String>(maskedPan);
    }
    if (!nullToAbsent || cardTokenHash != null) {
      map['card_token_hash'] = Variable<String>(cardTokenHash);
    }
    if (!nullToAbsent || gatewayIntentId != null) {
      map['gateway_intent_id'] = Variable<String>(gatewayIntentId);
    }
    if (!nullToAbsent || batchId != null) {
      map['batch_id'] = Variable<String>(batchId);
    }
    map['print_count'] = Variable<int>(printCount);
    if (!nullToAbsent || expiresAtMonotonicMs != null) {
      map['expires_at_monotonic_ms'] = Variable<int>(expiresAtMonotonicMs);
    }
    map['created_at_server_ms'] = Variable<int>(createdAtServerMs);
    map['updated_at_server_ms'] = Variable<int>(updatedAtServerMs);
    return map;
  }

  PaymentLegsCompanion toCompanion(bool nullToAbsent) {
    return PaymentLegsCompanion(
      id: Value(id),
      orderId: Value(orderId),
      legIndex: Value(legIndex),
      idempotencyKey: Value(idempotencyKey),
      tenderType: Value(tenderType),
      currencyCode: Value(currencyCode),
      amountMinor: Value(amountMinor),
      cashTenderedMinor: cashTenderedMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(cashTenderedMinor),
      cashChangeMinor: cashChangeMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(cashChangeMinor),
      fsmState: Value(fsmState),
      fsmRank: Value(fsmRank),
      serverEventSeq: Value(serverEventSeq),
      edcReference: edcReference == null && nullToAbsent
          ? const Value.absent()
          : Value(edcReference),
      approvalCode: approvalCode == null && nullToAbsent
          ? const Value.absent()
          : Value(approvalCode),
      maskedPan: maskedPan == null && nullToAbsent ? const Value.absent() : Value(maskedPan),
      cardTokenHash: cardTokenHash == null && nullToAbsent
          ? const Value.absent()
          : Value(cardTokenHash),
      gatewayIntentId: gatewayIntentId == null && nullToAbsent
          ? const Value.absent()
          : Value(gatewayIntentId),
      batchId: batchId == null && nullToAbsent ? const Value.absent() : Value(batchId),
      printCount: Value(printCount),
      expiresAtMonotonicMs: expiresAtMonotonicMs == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAtMonotonicMs),
      createdAtServerMs: Value(createdAtServerMs),
      updatedAtServerMs: Value(updatedAtServerMs),
    );
  }

  factory PaymentLegRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PaymentLegRow(
      id: serializer.fromJson<String>(json['id']),
      orderId: serializer.fromJson<String>(json['orderId']),
      legIndex: serializer.fromJson<int>(json['legIndex']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      tenderType: serializer.fromJson<TenderType>(json['tenderType']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      cashTenderedMinor: serializer.fromJson<int?>(json['cashTenderedMinor']),
      cashChangeMinor: serializer.fromJson<int?>(json['cashChangeMinor']),
      fsmState: serializer.fromJson<PaymentLegState>(json['fsmState']),
      fsmRank: serializer.fromJson<int>(json['fsmRank']),
      serverEventSeq: serializer.fromJson<int>(json['serverEventSeq']),
      edcReference: serializer.fromJson<String?>(json['edcReference']),
      approvalCode: serializer.fromJson<String?>(json['approvalCode']),
      maskedPan: serializer.fromJson<String?>(json['maskedPan']),
      cardTokenHash: serializer.fromJson<String?>(json['cardTokenHash']),
      gatewayIntentId: serializer.fromJson<String?>(json['gatewayIntentId']),
      batchId: serializer.fromJson<String?>(json['batchId']),
      printCount: serializer.fromJson<int>(json['printCount']),
      expiresAtMonotonicMs: serializer.fromJson<int?>(json['expiresAtMonotonicMs']),
      createdAtServerMs: serializer.fromJson<int>(json['createdAtServerMs']),
      updatedAtServerMs: serializer.fromJson<int>(json['updatedAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orderId': serializer.toJson<String>(orderId),
      'legIndex': serializer.toJson<int>(legIndex),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'tenderType': serializer.toJson<TenderType>(tenderType),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'cashTenderedMinor': serializer.toJson<int?>(cashTenderedMinor),
      'cashChangeMinor': serializer.toJson<int?>(cashChangeMinor),
      'fsmState': serializer.toJson<PaymentLegState>(fsmState),
      'fsmRank': serializer.toJson<int>(fsmRank),
      'serverEventSeq': serializer.toJson<int>(serverEventSeq),
      'edcReference': serializer.toJson<String?>(edcReference),
      'approvalCode': serializer.toJson<String?>(approvalCode),
      'maskedPan': serializer.toJson<String?>(maskedPan),
      'cardTokenHash': serializer.toJson<String?>(cardTokenHash),
      'gatewayIntentId': serializer.toJson<String?>(gatewayIntentId),
      'batchId': serializer.toJson<String?>(batchId),
      'printCount': serializer.toJson<int>(printCount),
      'expiresAtMonotonicMs': serializer.toJson<int?>(expiresAtMonotonicMs),
      'createdAtServerMs': serializer.toJson<int>(createdAtServerMs),
      'updatedAtServerMs': serializer.toJson<int>(updatedAtServerMs),
    };
  }

  PaymentLegRow copyWith({
    String? id,
    String? orderId,
    int? legIndex,
    String? idempotencyKey,
    TenderType? tenderType,
    String? currencyCode,
    int? amountMinor,
    Value<int?> cashTenderedMinor = const Value.absent(),
    Value<int?> cashChangeMinor = const Value.absent(),
    PaymentLegState? fsmState,
    int? fsmRank,
    int? serverEventSeq,
    Value<String?> edcReference = const Value.absent(),
    Value<String?> approvalCode = const Value.absent(),
    Value<String?> maskedPan = const Value.absent(),
    Value<String?> cardTokenHash = const Value.absent(),
    Value<String?> gatewayIntentId = const Value.absent(),
    Value<String?> batchId = const Value.absent(),
    int? printCount,
    Value<int?> expiresAtMonotonicMs = const Value.absent(),
    int? createdAtServerMs,
    int? updatedAtServerMs,
  }) => PaymentLegRow(
    id: id ?? this.id,
    orderId: orderId ?? this.orderId,
    legIndex: legIndex ?? this.legIndex,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    tenderType: tenderType ?? this.tenderType,
    currencyCode: currencyCode ?? this.currencyCode,
    amountMinor: amountMinor ?? this.amountMinor,
    cashTenderedMinor: cashTenderedMinor.present ? cashTenderedMinor.value : this.cashTenderedMinor,
    cashChangeMinor: cashChangeMinor.present ? cashChangeMinor.value : this.cashChangeMinor,
    fsmState: fsmState ?? this.fsmState,
    fsmRank: fsmRank ?? this.fsmRank,
    serverEventSeq: serverEventSeq ?? this.serverEventSeq,
    edcReference: edcReference.present ? edcReference.value : this.edcReference,
    approvalCode: approvalCode.present ? approvalCode.value : this.approvalCode,
    maskedPan: maskedPan.present ? maskedPan.value : this.maskedPan,
    cardTokenHash: cardTokenHash.present ? cardTokenHash.value : this.cardTokenHash,
    gatewayIntentId: gatewayIntentId.present ? gatewayIntentId.value : this.gatewayIntentId,
    batchId: batchId.present ? batchId.value : this.batchId,
    printCount: printCount ?? this.printCount,
    expiresAtMonotonicMs: expiresAtMonotonicMs.present
        ? expiresAtMonotonicMs.value
        : this.expiresAtMonotonicMs,
    createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
    updatedAtServerMs: updatedAtServerMs ?? this.updatedAtServerMs,
  );
  PaymentLegRow copyWithCompanion(PaymentLegsCompanion data) {
    return PaymentLegRow(
      id: data.id.present ? data.id.value : this.id,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      legIndex: data.legIndex.present ? data.legIndex.value : this.legIndex,
      idempotencyKey: data.idempotencyKey.present ? data.idempotencyKey.value : this.idempotencyKey,
      tenderType: data.tenderType.present ? data.tenderType.value : this.tenderType,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      amountMinor: data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      cashTenderedMinor: data.cashTenderedMinor.present
          ? data.cashTenderedMinor.value
          : this.cashTenderedMinor,
      cashChangeMinor: data.cashChangeMinor.present
          ? data.cashChangeMinor.value
          : this.cashChangeMinor,
      fsmState: data.fsmState.present ? data.fsmState.value : this.fsmState,
      fsmRank: data.fsmRank.present ? data.fsmRank.value : this.fsmRank,
      serverEventSeq: data.serverEventSeq.present ? data.serverEventSeq.value : this.serverEventSeq,
      edcReference: data.edcReference.present ? data.edcReference.value : this.edcReference,
      approvalCode: data.approvalCode.present ? data.approvalCode.value : this.approvalCode,
      maskedPan: data.maskedPan.present ? data.maskedPan.value : this.maskedPan,
      cardTokenHash: data.cardTokenHash.present ? data.cardTokenHash.value : this.cardTokenHash,
      gatewayIntentId: data.gatewayIntentId.present
          ? data.gatewayIntentId.value
          : this.gatewayIntentId,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      printCount: data.printCount.present ? data.printCount.value : this.printCount,
      expiresAtMonotonicMs: data.expiresAtMonotonicMs.present
          ? data.expiresAtMonotonicMs.value
          : this.expiresAtMonotonicMs,
      createdAtServerMs: data.createdAtServerMs.present
          ? data.createdAtServerMs.value
          : this.createdAtServerMs,
      updatedAtServerMs: data.updatedAtServerMs.present
          ? data.updatedAtServerMs.value
          : this.updatedAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PaymentLegRow(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('legIndex: $legIndex, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('tenderType: $tenderType, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('cashTenderedMinor: $cashTenderedMinor, ')
          ..write('cashChangeMinor: $cashChangeMinor, ')
          ..write('fsmState: $fsmState, ')
          ..write('fsmRank: $fsmRank, ')
          ..write('serverEventSeq: $serverEventSeq, ')
          ..write('edcReference: $edcReference, ')
          ..write('approvalCode: $approvalCode, ')
          ..write('maskedPan: $maskedPan, ')
          ..write('cardTokenHash: $cardTokenHash, ')
          ..write('gatewayIntentId: $gatewayIntentId, ')
          ..write('batchId: $batchId, ')
          ..write('printCount: $printCount, ')
          ..write('expiresAtMonotonicMs: $expiresAtMonotonicMs, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('updatedAtServerMs: $updatedAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    orderId,
    legIndex,
    idempotencyKey,
    tenderType,
    currencyCode,
    amountMinor,
    cashTenderedMinor,
    cashChangeMinor,
    fsmState,
    fsmRank,
    serverEventSeq,
    edcReference,
    approvalCode,
    maskedPan,
    cardTokenHash,
    gatewayIntentId,
    batchId,
    printCount,
    expiresAtMonotonicMs,
    createdAtServerMs,
    updatedAtServerMs,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaymentLegRow &&
          other.id == this.id &&
          other.orderId == this.orderId &&
          other.legIndex == this.legIndex &&
          other.idempotencyKey == this.idempotencyKey &&
          other.tenderType == this.tenderType &&
          other.currencyCode == this.currencyCode &&
          other.amountMinor == this.amountMinor &&
          other.cashTenderedMinor == this.cashTenderedMinor &&
          other.cashChangeMinor == this.cashChangeMinor &&
          other.fsmState == this.fsmState &&
          other.fsmRank == this.fsmRank &&
          other.serverEventSeq == this.serverEventSeq &&
          other.edcReference == this.edcReference &&
          other.approvalCode == this.approvalCode &&
          other.maskedPan == this.maskedPan &&
          other.cardTokenHash == this.cardTokenHash &&
          other.gatewayIntentId == this.gatewayIntentId &&
          other.batchId == this.batchId &&
          other.printCount == this.printCount &&
          other.expiresAtMonotonicMs == this.expiresAtMonotonicMs &&
          other.createdAtServerMs == this.createdAtServerMs &&
          other.updatedAtServerMs == this.updatedAtServerMs);
}

class PaymentLegsCompanion extends UpdateCompanion<PaymentLegRow> {
  final Value<String> id;
  final Value<String> orderId;
  final Value<int> legIndex;
  final Value<String> idempotencyKey;
  final Value<TenderType> tenderType;
  final Value<String> currencyCode;
  final Value<int> amountMinor;
  final Value<int?> cashTenderedMinor;
  final Value<int?> cashChangeMinor;
  final Value<PaymentLegState> fsmState;
  final Value<int> fsmRank;
  final Value<int> serverEventSeq;
  final Value<String?> edcReference;
  final Value<String?> approvalCode;
  final Value<String?> maskedPan;
  final Value<String?> cardTokenHash;
  final Value<String?> gatewayIntentId;
  final Value<String?> batchId;
  final Value<int> printCount;
  final Value<int?> expiresAtMonotonicMs;
  final Value<int> createdAtServerMs;
  final Value<int> updatedAtServerMs;
  final Value<int> rowid;
  const PaymentLegsCompanion({
    this.id = const Value.absent(),
    this.orderId = const Value.absent(),
    this.legIndex = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.tenderType = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.cashTenderedMinor = const Value.absent(),
    this.cashChangeMinor = const Value.absent(),
    this.fsmState = const Value.absent(),
    this.fsmRank = const Value.absent(),
    this.serverEventSeq = const Value.absent(),
    this.edcReference = const Value.absent(),
    this.approvalCode = const Value.absent(),
    this.maskedPan = const Value.absent(),
    this.cardTokenHash = const Value.absent(),
    this.gatewayIntentId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.printCount = const Value.absent(),
    this.expiresAtMonotonicMs = const Value.absent(),
    this.createdAtServerMs = const Value.absent(),
    this.updatedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PaymentLegsCompanion.insert({
    required String id,
    required String orderId,
    required int legIndex,
    required String idempotencyKey,
    required TenderType tenderType,
    required String currencyCode,
    required int amountMinor,
    this.cashTenderedMinor = const Value.absent(),
    this.cashChangeMinor = const Value.absent(),
    required PaymentLegState fsmState,
    required int fsmRank,
    this.serverEventSeq = const Value.absent(),
    this.edcReference = const Value.absent(),
    this.approvalCode = const Value.absent(),
    this.maskedPan = const Value.absent(),
    this.cardTokenHash = const Value.absent(),
    this.gatewayIntentId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.printCount = const Value.absent(),
    this.expiresAtMonotonicMs = const Value.absent(),
    required int createdAtServerMs,
    required int updatedAtServerMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orderId = Value(orderId),
       legIndex = Value(legIndex),
       idempotencyKey = Value(idempotencyKey),
       tenderType = Value(tenderType),
       currencyCode = Value(currencyCode),
       amountMinor = Value(amountMinor),
       fsmState = Value(fsmState),
       fsmRank = Value(fsmRank),
       createdAtServerMs = Value(createdAtServerMs),
       updatedAtServerMs = Value(updatedAtServerMs);
  static Insertable<PaymentLegRow> custom({
    Expression<String>? id,
    Expression<String>? orderId,
    Expression<int>? legIndex,
    Expression<String>? idempotencyKey,
    Expression<String>? tenderType,
    Expression<String>? currencyCode,
    Expression<int>? amountMinor,
    Expression<int>? cashTenderedMinor,
    Expression<int>? cashChangeMinor,
    Expression<String>? fsmState,
    Expression<int>? fsmRank,
    Expression<int>? serverEventSeq,
    Expression<String>? edcReference,
    Expression<String>? approvalCode,
    Expression<String>? maskedPan,
    Expression<String>? cardTokenHash,
    Expression<String>? gatewayIntentId,
    Expression<String>? batchId,
    Expression<int>? printCount,
    Expression<int>? expiresAtMonotonicMs,
    Expression<int>? createdAtServerMs,
    Expression<int>? updatedAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      if (legIndex != null) 'leg_index': legIndex,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (tenderType != null) 'tender_type': tenderType,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (cashTenderedMinor != null) 'cash_tendered_minor': cashTenderedMinor,
      if (cashChangeMinor != null) 'cash_change_minor': cashChangeMinor,
      if (fsmState != null) 'fsm_state': fsmState,
      if (fsmRank != null) 'fsm_rank': fsmRank,
      if (serverEventSeq != null) 'server_event_seq': serverEventSeq,
      if (edcReference != null) 'edc_reference': edcReference,
      if (approvalCode != null) 'approval_code': approvalCode,
      if (maskedPan != null) 'masked_pan': maskedPan,
      if (cardTokenHash != null) 'card_token_hash': cardTokenHash,
      if (gatewayIntentId != null) 'gateway_intent_id': gatewayIntentId,
      if (batchId != null) 'batch_id': batchId,
      if (printCount != null) 'print_count': printCount,
      if (expiresAtMonotonicMs != null) 'expires_at_monotonic_ms': expiresAtMonotonicMs,
      if (createdAtServerMs != null) 'created_at_server_ms': createdAtServerMs,
      if (updatedAtServerMs != null) 'updated_at_server_ms': updatedAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PaymentLegsCompanion copyWith({
    Value<String>? id,
    Value<String>? orderId,
    Value<int>? legIndex,
    Value<String>? idempotencyKey,
    Value<TenderType>? tenderType,
    Value<String>? currencyCode,
    Value<int>? amountMinor,
    Value<int?>? cashTenderedMinor,
    Value<int?>? cashChangeMinor,
    Value<PaymentLegState>? fsmState,
    Value<int>? fsmRank,
    Value<int>? serverEventSeq,
    Value<String?>? edcReference,
    Value<String?>? approvalCode,
    Value<String?>? maskedPan,
    Value<String?>? cardTokenHash,
    Value<String?>? gatewayIntentId,
    Value<String?>? batchId,
    Value<int>? printCount,
    Value<int?>? expiresAtMonotonicMs,
    Value<int>? createdAtServerMs,
    Value<int>? updatedAtServerMs,
    Value<int>? rowid,
  }) {
    return PaymentLegsCompanion(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      legIndex: legIndex ?? this.legIndex,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      tenderType: tenderType ?? this.tenderType,
      currencyCode: currencyCode ?? this.currencyCode,
      amountMinor: amountMinor ?? this.amountMinor,
      cashTenderedMinor: cashTenderedMinor ?? this.cashTenderedMinor,
      cashChangeMinor: cashChangeMinor ?? this.cashChangeMinor,
      fsmState: fsmState ?? this.fsmState,
      fsmRank: fsmRank ?? this.fsmRank,
      serverEventSeq: serverEventSeq ?? this.serverEventSeq,
      edcReference: edcReference ?? this.edcReference,
      approvalCode: approvalCode ?? this.approvalCode,
      maskedPan: maskedPan ?? this.maskedPan,
      cardTokenHash: cardTokenHash ?? this.cardTokenHash,
      gatewayIntentId: gatewayIntentId ?? this.gatewayIntentId,
      batchId: batchId ?? this.batchId,
      printCount: printCount ?? this.printCount,
      expiresAtMonotonicMs: expiresAtMonotonicMs ?? this.expiresAtMonotonicMs,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      updatedAtServerMs: updatedAtServerMs ?? this.updatedAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (legIndex.present) {
      map['leg_index'] = Variable<int>(legIndex.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (tenderType.present) {
      map['tender_type'] = Variable<String>(
        $PaymentLegsTable.$convertertenderType.toSql(tenderType.value),
      );
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (cashTenderedMinor.present) {
      map['cash_tendered_minor'] = Variable<int>(cashTenderedMinor.value);
    }
    if (cashChangeMinor.present) {
      map['cash_change_minor'] = Variable<int>(cashChangeMinor.value);
    }
    if (fsmState.present) {
      map['fsm_state'] = Variable<String>(
        $PaymentLegsTable.$converterfsmState.toSql(fsmState.value),
      );
    }
    if (fsmRank.present) {
      map['fsm_rank'] = Variable<int>(fsmRank.value);
    }
    if (serverEventSeq.present) {
      map['server_event_seq'] = Variable<int>(serverEventSeq.value);
    }
    if (edcReference.present) {
      map['edc_reference'] = Variable<String>(edcReference.value);
    }
    if (approvalCode.present) {
      map['approval_code'] = Variable<String>(approvalCode.value);
    }
    if (maskedPan.present) {
      map['masked_pan'] = Variable<String>(maskedPan.value);
    }
    if (cardTokenHash.present) {
      map['card_token_hash'] = Variable<String>(cardTokenHash.value);
    }
    if (gatewayIntentId.present) {
      map['gateway_intent_id'] = Variable<String>(gatewayIntentId.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (printCount.present) {
      map['print_count'] = Variable<int>(printCount.value);
    }
    if (expiresAtMonotonicMs.present) {
      map['expires_at_monotonic_ms'] = Variable<int>(expiresAtMonotonicMs.value);
    }
    if (createdAtServerMs.present) {
      map['created_at_server_ms'] = Variable<int>(createdAtServerMs.value);
    }
    if (updatedAtServerMs.present) {
      map['updated_at_server_ms'] = Variable<int>(updatedAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PaymentLegsCompanion(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('legIndex: $legIndex, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('tenderType: $tenderType, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('cashTenderedMinor: $cashTenderedMinor, ')
          ..write('cashChangeMinor: $cashChangeMinor, ')
          ..write('fsmState: $fsmState, ')
          ..write('fsmRank: $fsmRank, ')
          ..write('serverEventSeq: $serverEventSeq, ')
          ..write('edcReference: $edcReference, ')
          ..write('approvalCode: $approvalCode, ')
          ..write('maskedPan: $maskedPan, ')
          ..write('cardTokenHash: $cardTokenHash, ')
          ..write('gatewayIntentId: $gatewayIntentId, ')
          ..write('batchId: $batchId, ')
          ..write('printCount: $printCount, ')
          ..write('expiresAtMonotonicMs: $expiresAtMonotonicMs, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('updatedAtServerMs: $updatedAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LedgerEntriesTable extends LedgerEntries
    with TableInfo<$LedgerEntriesTable, LedgerEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LedgerEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _journalBatchIdMeta = const VerificationMeta('journalBatchId');
  @override
  late final GeneratedColumn<String> journalBatchId = GeneratedColumn<String>(
    'journal_batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta('orderId');
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _paymentLegIdMeta = const VerificationMeta('paymentLegId');
  @override
  late final GeneratedColumn<String> paymentLegId = GeneratedColumn<String>(
    'payment_leg_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payment_legs (id) ON DELETE RESTRICT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AccountCode, String> accountCode =
      GeneratedColumn<String>(
        'account_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountCode>($LedgerEntriesTable.$converteraccountCode);
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _debitMinorMeta = const VerificationMeta('debitMinor');
  @override
  late final GeneratedColumn<int> debitMinor = GeneratedColumn<int>(
    'debit_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creditMinorMeta = const VerificationMeta('creditMinor');
  @override
  late final GeneratedColumn<int> creditMinor = GeneratedColumn<int>(
    'credit_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<LedgerEntryType, String> entryType =
      GeneratedColumn<String>(
        'entry_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LedgerEntryType>($LedgerEntriesTable.$converterentryType);
  static const VerificationMeta _entryHashMeta = const VerificationMeta('entryHash');
  @override
  late final GeneratedColumn<String> entryHash = GeneratedColumn<String>(
    'entry_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtServerMsMeta = const VerificationMeta(
    'createdAtServerMs',
  );
  @override
  late final GeneratedColumn<int> createdAtServerMs = GeneratedColumn<int>(
    'created_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    journalBatchId,
    orderId,
    paymentLegId,
    accountCode,
    currencyCode,
    debitMinor,
    creditMinor,
    entryType,
    entryHash,
    createdAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ledger_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<LedgerEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('journal_batch_id')) {
      context.handle(
        _journalBatchIdMeta,
        journalBatchId.isAcceptableOrUnknown(data['journal_batch_id']!, _journalBatchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_journalBatchIdMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(_orderIdMeta, orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta));
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('payment_leg_id')) {
      context.handle(
        _paymentLegIdMeta,
        paymentLegId.isAcceptableOrUnknown(data['payment_leg_id']!, _paymentLegIdMeta),
      );
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('debit_minor')) {
      context.handle(
        _debitMinorMeta,
        debitMinor.isAcceptableOrUnknown(data['debit_minor']!, _debitMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_debitMinorMeta);
    }
    if (data.containsKey('credit_minor')) {
      context.handle(
        _creditMinorMeta,
        creditMinor.isAcceptableOrUnknown(data['credit_minor']!, _creditMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_creditMinorMeta);
    }
    if (data.containsKey('entry_hash')) {
      context.handle(
        _entryHashMeta,
        entryHash.isAcceptableOrUnknown(data['entry_hash']!, _entryHashMeta),
      );
    } else if (isInserting) {
      context.missing(_entryHashMeta);
    }
    if (data.containsKey('created_at_server_ms')) {
      context.handle(
        _createdAtServerMsMeta,
        createdAtServerMs.isAcceptableOrUnknown(
          data['created_at_server_ms']!,
          _createdAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtServerMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LedgerEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LedgerEntryRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      journalBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}journal_batch_id'],
      )!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      paymentLegId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_leg_id'],
      ),
      accountCode: $LedgerEntriesTable.$converteraccountCode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}account_code'],
        )!,
      ),
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      debitMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}debit_minor'],
      )!,
      creditMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_minor'],
      )!,
      entryType: $LedgerEntriesTable.$converterentryType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}entry_type'],
        )!,
      ),
      entryHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_hash'],
      )!,
      createdAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_server_ms'],
      )!,
    );
  }

  @override
  $LedgerEntriesTable createAlias(String alias) {
    return $LedgerEntriesTable(attachedDatabase, alias);
  }

  static TypeConverter<AccountCode, String> $converteraccountCode = accountCodeConverter;
  static TypeConverter<LedgerEntryType, String> $converterentryType = ledgerEntryTypeConverter;
}

class LedgerEntryRow extends DataClass implements Insertable<LedgerEntryRow> {
  final String id;
  final String journalBatchId;
  final String orderId;
  final String? paymentLegId;
  final AccountCode accountCode;
  final String currencyCode;
  final int debitMinor;
  final int creditMinor;
  final LedgerEntryType entryType;
  final String entryHash;
  final int createdAtServerMs;
  const LedgerEntryRow({
    required this.id,
    required this.journalBatchId,
    required this.orderId,
    this.paymentLegId,
    required this.accountCode,
    required this.currencyCode,
    required this.debitMinor,
    required this.creditMinor,
    required this.entryType,
    required this.entryHash,
    required this.createdAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['journal_batch_id'] = Variable<String>(journalBatchId);
    map['order_id'] = Variable<String>(orderId);
    if (!nullToAbsent || paymentLegId != null) {
      map['payment_leg_id'] = Variable<String>(paymentLegId);
    }
    {
      map['account_code'] = Variable<String>(
        $LedgerEntriesTable.$converteraccountCode.toSql(accountCode),
      );
    }
    map['currency_code'] = Variable<String>(currencyCode);
    map['debit_minor'] = Variable<int>(debitMinor);
    map['credit_minor'] = Variable<int>(creditMinor);
    {
      map['entry_type'] = Variable<String>(
        $LedgerEntriesTable.$converterentryType.toSql(entryType),
      );
    }
    map['entry_hash'] = Variable<String>(entryHash);
    map['created_at_server_ms'] = Variable<int>(createdAtServerMs);
    return map;
  }

  LedgerEntriesCompanion toCompanion(bool nullToAbsent) {
    return LedgerEntriesCompanion(
      id: Value(id),
      journalBatchId: Value(journalBatchId),
      orderId: Value(orderId),
      paymentLegId: paymentLegId == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentLegId),
      accountCode: Value(accountCode),
      currencyCode: Value(currencyCode),
      debitMinor: Value(debitMinor),
      creditMinor: Value(creditMinor),
      entryType: Value(entryType),
      entryHash: Value(entryHash),
      createdAtServerMs: Value(createdAtServerMs),
    );
  }

  factory LedgerEntryRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LedgerEntryRow(
      id: serializer.fromJson<String>(json['id']),
      journalBatchId: serializer.fromJson<String>(json['journalBatchId']),
      orderId: serializer.fromJson<String>(json['orderId']),
      paymentLegId: serializer.fromJson<String?>(json['paymentLegId']),
      accountCode: serializer.fromJson<AccountCode>(json['accountCode']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      debitMinor: serializer.fromJson<int>(json['debitMinor']),
      creditMinor: serializer.fromJson<int>(json['creditMinor']),
      entryType: serializer.fromJson<LedgerEntryType>(json['entryType']),
      entryHash: serializer.fromJson<String>(json['entryHash']),
      createdAtServerMs: serializer.fromJson<int>(json['createdAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'journalBatchId': serializer.toJson<String>(journalBatchId),
      'orderId': serializer.toJson<String>(orderId),
      'paymentLegId': serializer.toJson<String?>(paymentLegId),
      'accountCode': serializer.toJson<AccountCode>(accountCode),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'debitMinor': serializer.toJson<int>(debitMinor),
      'creditMinor': serializer.toJson<int>(creditMinor),
      'entryType': serializer.toJson<LedgerEntryType>(entryType),
      'entryHash': serializer.toJson<String>(entryHash),
      'createdAtServerMs': serializer.toJson<int>(createdAtServerMs),
    };
  }

  LedgerEntryRow copyWith({
    String? id,
    String? journalBatchId,
    String? orderId,
    Value<String?> paymentLegId = const Value.absent(),
    AccountCode? accountCode,
    String? currencyCode,
    int? debitMinor,
    int? creditMinor,
    LedgerEntryType? entryType,
    String? entryHash,
    int? createdAtServerMs,
  }) => LedgerEntryRow(
    id: id ?? this.id,
    journalBatchId: journalBatchId ?? this.journalBatchId,
    orderId: orderId ?? this.orderId,
    paymentLegId: paymentLegId.present ? paymentLegId.value : this.paymentLegId,
    accountCode: accountCode ?? this.accountCode,
    currencyCode: currencyCode ?? this.currencyCode,
    debitMinor: debitMinor ?? this.debitMinor,
    creditMinor: creditMinor ?? this.creditMinor,
    entryType: entryType ?? this.entryType,
    entryHash: entryHash ?? this.entryHash,
    createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
  );
  LedgerEntryRow copyWithCompanion(LedgerEntriesCompanion data) {
    return LedgerEntryRow(
      id: data.id.present ? data.id.value : this.id,
      journalBatchId: data.journalBatchId.present ? data.journalBatchId.value : this.journalBatchId,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      paymentLegId: data.paymentLegId.present ? data.paymentLegId.value : this.paymentLegId,
      accountCode: data.accountCode.present ? data.accountCode.value : this.accountCode,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      debitMinor: data.debitMinor.present ? data.debitMinor.value : this.debitMinor,
      creditMinor: data.creditMinor.present ? data.creditMinor.value : this.creditMinor,
      entryType: data.entryType.present ? data.entryType.value : this.entryType,
      entryHash: data.entryHash.present ? data.entryHash.value : this.entryHash,
      createdAtServerMs: data.createdAtServerMs.present
          ? data.createdAtServerMs.value
          : this.createdAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LedgerEntryRow(')
          ..write('id: $id, ')
          ..write('journalBatchId: $journalBatchId, ')
          ..write('orderId: $orderId, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('accountCode: $accountCode, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('debitMinor: $debitMinor, ')
          ..write('creditMinor: $creditMinor, ')
          ..write('entryType: $entryType, ')
          ..write('entryHash: $entryHash, ')
          ..write('createdAtServerMs: $createdAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    journalBatchId,
    orderId,
    paymentLegId,
    accountCode,
    currencyCode,
    debitMinor,
    creditMinor,
    entryType,
    entryHash,
    createdAtServerMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LedgerEntryRow &&
          other.id == this.id &&
          other.journalBatchId == this.journalBatchId &&
          other.orderId == this.orderId &&
          other.paymentLegId == this.paymentLegId &&
          other.accountCode == this.accountCode &&
          other.currencyCode == this.currencyCode &&
          other.debitMinor == this.debitMinor &&
          other.creditMinor == this.creditMinor &&
          other.entryType == this.entryType &&
          other.entryHash == this.entryHash &&
          other.createdAtServerMs == this.createdAtServerMs);
}

class LedgerEntriesCompanion extends UpdateCompanion<LedgerEntryRow> {
  final Value<String> id;
  final Value<String> journalBatchId;
  final Value<String> orderId;
  final Value<String?> paymentLegId;
  final Value<AccountCode> accountCode;
  final Value<String> currencyCode;
  final Value<int> debitMinor;
  final Value<int> creditMinor;
  final Value<LedgerEntryType> entryType;
  final Value<String> entryHash;
  final Value<int> createdAtServerMs;
  final Value<int> rowid;
  const LedgerEntriesCompanion({
    this.id = const Value.absent(),
    this.journalBatchId = const Value.absent(),
    this.orderId = const Value.absent(),
    this.paymentLegId = const Value.absent(),
    this.accountCode = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.debitMinor = const Value.absent(),
    this.creditMinor = const Value.absent(),
    this.entryType = const Value.absent(),
    this.entryHash = const Value.absent(),
    this.createdAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LedgerEntriesCompanion.insert({
    required String id,
    required String journalBatchId,
    required String orderId,
    this.paymentLegId = const Value.absent(),
    required AccountCode accountCode,
    required String currencyCode,
    required int debitMinor,
    required int creditMinor,
    required LedgerEntryType entryType,
    required String entryHash,
    required int createdAtServerMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       journalBatchId = Value(journalBatchId),
       orderId = Value(orderId),
       accountCode = Value(accountCode),
       currencyCode = Value(currencyCode),
       debitMinor = Value(debitMinor),
       creditMinor = Value(creditMinor),
       entryType = Value(entryType),
       entryHash = Value(entryHash),
       createdAtServerMs = Value(createdAtServerMs);
  static Insertable<LedgerEntryRow> custom({
    Expression<String>? id,
    Expression<String>? journalBatchId,
    Expression<String>? orderId,
    Expression<String>? paymentLegId,
    Expression<String>? accountCode,
    Expression<String>? currencyCode,
    Expression<int>? debitMinor,
    Expression<int>? creditMinor,
    Expression<String>? entryType,
    Expression<String>? entryHash,
    Expression<int>? createdAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (journalBatchId != null) 'journal_batch_id': journalBatchId,
      if (orderId != null) 'order_id': orderId,
      if (paymentLegId != null) 'payment_leg_id': paymentLegId,
      if (accountCode != null) 'account_code': accountCode,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (debitMinor != null) 'debit_minor': debitMinor,
      if (creditMinor != null) 'credit_minor': creditMinor,
      if (entryType != null) 'entry_type': entryType,
      if (entryHash != null) 'entry_hash': entryHash,
      if (createdAtServerMs != null) 'created_at_server_ms': createdAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LedgerEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? journalBatchId,
    Value<String>? orderId,
    Value<String?>? paymentLegId,
    Value<AccountCode>? accountCode,
    Value<String>? currencyCode,
    Value<int>? debitMinor,
    Value<int>? creditMinor,
    Value<LedgerEntryType>? entryType,
    Value<String>? entryHash,
    Value<int>? createdAtServerMs,
    Value<int>? rowid,
  }) {
    return LedgerEntriesCompanion(
      id: id ?? this.id,
      journalBatchId: journalBatchId ?? this.journalBatchId,
      orderId: orderId ?? this.orderId,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      accountCode: accountCode ?? this.accountCode,
      currencyCode: currencyCode ?? this.currencyCode,
      debitMinor: debitMinor ?? this.debitMinor,
      creditMinor: creditMinor ?? this.creditMinor,
      entryType: entryType ?? this.entryType,
      entryHash: entryHash ?? this.entryHash,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (journalBatchId.present) {
      map['journal_batch_id'] = Variable<String>(journalBatchId.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (paymentLegId.present) {
      map['payment_leg_id'] = Variable<String>(paymentLegId.value);
    }
    if (accountCode.present) {
      map['account_code'] = Variable<String>(
        $LedgerEntriesTable.$converteraccountCode.toSql(accountCode.value),
      );
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (debitMinor.present) {
      map['debit_minor'] = Variable<int>(debitMinor.value);
    }
    if (creditMinor.present) {
      map['credit_minor'] = Variable<int>(creditMinor.value);
    }
    if (entryType.present) {
      map['entry_type'] = Variable<String>(
        $LedgerEntriesTable.$converterentryType.toSql(entryType.value),
      );
    }
    if (entryHash.present) {
      map['entry_hash'] = Variable<String>(entryHash.value);
    }
    if (createdAtServerMs.present) {
      map['created_at_server_ms'] = Variable<int>(createdAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LedgerEntriesCompanion(')
          ..write('id: $id, ')
          ..write('journalBatchId: $journalBatchId, ')
          ..write('orderId: $orderId, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('accountCode: $accountCode, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('debitMinor: $debitMinor, ')
          ..write('creditMinor: $creditMinor, ')
          ..write('entryType: $entryType, ')
          ..write('entryHash: $entryHash, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RefundRecordsTable extends RefundRecords
    with TableInfo<$RefundRecordsTable, RefundRecordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RefundRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta('orderId');
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _paymentLegIdMeta = const VerificationMeta('paymentLegId');
  @override
  late final GeneratedColumn<String> paymentLegId = GeneratedColumn<String>(
    'payment_leg_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payment_legs (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta('idempotencyKey');
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<StructuredReasonCode, String> reasonCode =
      GeneratedColumn<String>(
        'reason_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<StructuredReasonCode>($RefundRecordsTable.$converterreasonCode);
  static const VerificationMeta _authorizedBySupervisorIdMeta = const VerificationMeta(
    'authorizedBySupervisorId',
  );
  @override
  late final GeneratedColumn<String> authorizedBySupervisorId = GeneratedColumn<String>(
    'authorized_by_supervisor_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES operators (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _gatewayRefundRefMeta = const VerificationMeta('gatewayRefundRef');
  @override
  late final GeneratedColumn<String> gatewayRefundRef = GeneratedColumn<String>(
    'gateway_refund_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtServerMsMeta = const VerificationMeta(
    'createdAtServerMs',
  );
  @override
  late final GeneratedColumn<int> createdAtServerMs = GeneratedColumn<int>(
    'created_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orderId,
    paymentLegId,
    idempotencyKey,
    currencyCode,
    amountMinor,
    reasonCode,
    authorizedBySupervisorId,
    gatewayRefundRef,
    createdAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'refund_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<RefundRecordRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(_orderIdMeta, orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta));
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('payment_leg_id')) {
      context.handle(
        _paymentLegIdMeta,
        paymentLegId.isAcceptableOrUnknown(data['payment_leg_id']!, _paymentLegIdMeta),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(data['idempotency_key']!, _idempotencyKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(data['amount_minor']!, _amountMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('authorized_by_supervisor_id')) {
      context.handle(
        _authorizedBySupervisorIdMeta,
        authorizedBySupervisorId.isAcceptableOrUnknown(
          data['authorized_by_supervisor_id']!,
          _authorizedBySupervisorIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_authorizedBySupervisorIdMeta);
    }
    if (data.containsKey('gateway_refund_ref')) {
      context.handle(
        _gatewayRefundRefMeta,
        gatewayRefundRef.isAcceptableOrUnknown(data['gateway_refund_ref']!, _gatewayRefundRefMeta),
      );
    }
    if (data.containsKey('created_at_server_ms')) {
      context.handle(
        _createdAtServerMsMeta,
        createdAtServerMs.isAcceptableOrUnknown(
          data['created_at_server_ms']!,
          _createdAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtServerMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RefundRecordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RefundRecordRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      paymentLegId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_leg_id'],
      ),
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      reasonCode: $RefundRecordsTable.$converterreasonCode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason_code'],
        )!,
      ),
      authorizedBySupervisorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}authorized_by_supervisor_id'],
      )!,
      gatewayRefundRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gateway_refund_ref'],
      ),
      createdAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_server_ms'],
      )!,
    );
  }

  @override
  $RefundRecordsTable createAlias(String alias) {
    return $RefundRecordsTable(attachedDatabase, alias);
  }

  static TypeConverter<StructuredReasonCode, String> $converterreasonCode = reasonCodeConverter;
}

class RefundRecordRow extends DataClass implements Insertable<RefundRecordRow> {
  final String id;
  final String orderId;
  final String? paymentLegId;
  final String idempotencyKey;
  final String currencyCode;
  final int amountMinor;
  final StructuredReasonCode reasonCode;
  final String authorizedBySupervisorId;
  final String? gatewayRefundRef;
  final int createdAtServerMs;
  const RefundRecordRow({
    required this.id,
    required this.orderId,
    this.paymentLegId,
    required this.idempotencyKey,
    required this.currencyCode,
    required this.amountMinor,
    required this.reasonCode,
    required this.authorizedBySupervisorId,
    this.gatewayRefundRef,
    required this.createdAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['order_id'] = Variable<String>(orderId);
    if (!nullToAbsent || paymentLegId != null) {
      map['payment_leg_id'] = Variable<String>(paymentLegId);
    }
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['currency_code'] = Variable<String>(currencyCode);
    map['amount_minor'] = Variable<int>(amountMinor);
    {
      map['reason_code'] = Variable<String>(
        $RefundRecordsTable.$converterreasonCode.toSql(reasonCode),
      );
    }
    map['authorized_by_supervisor_id'] = Variable<String>(authorizedBySupervisorId);
    if (!nullToAbsent || gatewayRefundRef != null) {
      map['gateway_refund_ref'] = Variable<String>(gatewayRefundRef);
    }
    map['created_at_server_ms'] = Variable<int>(createdAtServerMs);
    return map;
  }

  RefundRecordsCompanion toCompanion(bool nullToAbsent) {
    return RefundRecordsCompanion(
      id: Value(id),
      orderId: Value(orderId),
      paymentLegId: paymentLegId == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentLegId),
      idempotencyKey: Value(idempotencyKey),
      currencyCode: Value(currencyCode),
      amountMinor: Value(amountMinor),
      reasonCode: Value(reasonCode),
      authorizedBySupervisorId: Value(authorizedBySupervisorId),
      gatewayRefundRef: gatewayRefundRef == null && nullToAbsent
          ? const Value.absent()
          : Value(gatewayRefundRef),
      createdAtServerMs: Value(createdAtServerMs),
    );
  }

  factory RefundRecordRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RefundRecordRow(
      id: serializer.fromJson<String>(json['id']),
      orderId: serializer.fromJson<String>(json['orderId']),
      paymentLegId: serializer.fromJson<String?>(json['paymentLegId']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      reasonCode: serializer.fromJson<StructuredReasonCode>(json['reasonCode']),
      authorizedBySupervisorId: serializer.fromJson<String>(json['authorizedBySupervisorId']),
      gatewayRefundRef: serializer.fromJson<String?>(json['gatewayRefundRef']),
      createdAtServerMs: serializer.fromJson<int>(json['createdAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'orderId': serializer.toJson<String>(orderId),
      'paymentLegId': serializer.toJson<String?>(paymentLegId),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'reasonCode': serializer.toJson<StructuredReasonCode>(reasonCode),
      'authorizedBySupervisorId': serializer.toJson<String>(authorizedBySupervisorId),
      'gatewayRefundRef': serializer.toJson<String?>(gatewayRefundRef),
      'createdAtServerMs': serializer.toJson<int>(createdAtServerMs),
    };
  }

  RefundRecordRow copyWith({
    String? id,
    String? orderId,
    Value<String?> paymentLegId = const Value.absent(),
    String? idempotencyKey,
    String? currencyCode,
    int? amountMinor,
    StructuredReasonCode? reasonCode,
    String? authorizedBySupervisorId,
    Value<String?> gatewayRefundRef = const Value.absent(),
    int? createdAtServerMs,
  }) => RefundRecordRow(
    id: id ?? this.id,
    orderId: orderId ?? this.orderId,
    paymentLegId: paymentLegId.present ? paymentLegId.value : this.paymentLegId,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    currencyCode: currencyCode ?? this.currencyCode,
    amountMinor: amountMinor ?? this.amountMinor,
    reasonCode: reasonCode ?? this.reasonCode,
    authorizedBySupervisorId: authorizedBySupervisorId ?? this.authorizedBySupervisorId,
    gatewayRefundRef: gatewayRefundRef.present ? gatewayRefundRef.value : this.gatewayRefundRef,
    createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
  );
  RefundRecordRow copyWithCompanion(RefundRecordsCompanion data) {
    return RefundRecordRow(
      id: data.id.present ? data.id.value : this.id,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      paymentLegId: data.paymentLegId.present ? data.paymentLegId.value : this.paymentLegId,
      idempotencyKey: data.idempotencyKey.present ? data.idempotencyKey.value : this.idempotencyKey,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      amountMinor: data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      reasonCode: data.reasonCode.present ? data.reasonCode.value : this.reasonCode,
      authorizedBySupervisorId: data.authorizedBySupervisorId.present
          ? data.authorizedBySupervisorId.value
          : this.authorizedBySupervisorId,
      gatewayRefundRef: data.gatewayRefundRef.present
          ? data.gatewayRefundRef.value
          : this.gatewayRefundRef,
      createdAtServerMs: data.createdAtServerMs.present
          ? data.createdAtServerMs.value
          : this.createdAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RefundRecordRow(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('reasonCode: $reasonCode, ')
          ..write('authorizedBySupervisorId: $authorizedBySupervisorId, ')
          ..write('gatewayRefundRef: $gatewayRefundRef, ')
          ..write('createdAtServerMs: $createdAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orderId,
    paymentLegId,
    idempotencyKey,
    currencyCode,
    amountMinor,
    reasonCode,
    authorizedBySupervisorId,
    gatewayRefundRef,
    createdAtServerMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RefundRecordRow &&
          other.id == this.id &&
          other.orderId == this.orderId &&
          other.paymentLegId == this.paymentLegId &&
          other.idempotencyKey == this.idempotencyKey &&
          other.currencyCode == this.currencyCode &&
          other.amountMinor == this.amountMinor &&
          other.reasonCode == this.reasonCode &&
          other.authorizedBySupervisorId == this.authorizedBySupervisorId &&
          other.gatewayRefundRef == this.gatewayRefundRef &&
          other.createdAtServerMs == this.createdAtServerMs);
}

class RefundRecordsCompanion extends UpdateCompanion<RefundRecordRow> {
  final Value<String> id;
  final Value<String> orderId;
  final Value<String?> paymentLegId;
  final Value<String> idempotencyKey;
  final Value<String> currencyCode;
  final Value<int> amountMinor;
  final Value<StructuredReasonCode> reasonCode;
  final Value<String> authorizedBySupervisorId;
  final Value<String?> gatewayRefundRef;
  final Value<int> createdAtServerMs;
  final Value<int> rowid;
  const RefundRecordsCompanion({
    this.id = const Value.absent(),
    this.orderId = const Value.absent(),
    this.paymentLegId = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.reasonCode = const Value.absent(),
    this.authorizedBySupervisorId = const Value.absent(),
    this.gatewayRefundRef = const Value.absent(),
    this.createdAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RefundRecordsCompanion.insert({
    required String id,
    required String orderId,
    this.paymentLegId = const Value.absent(),
    required String idempotencyKey,
    required String currencyCode,
    required int amountMinor,
    required StructuredReasonCode reasonCode,
    required String authorizedBySupervisorId,
    this.gatewayRefundRef = const Value.absent(),
    required int createdAtServerMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       orderId = Value(orderId),
       idempotencyKey = Value(idempotencyKey),
       currencyCode = Value(currencyCode),
       amountMinor = Value(amountMinor),
       reasonCode = Value(reasonCode),
       authorizedBySupervisorId = Value(authorizedBySupervisorId),
       createdAtServerMs = Value(createdAtServerMs);
  static Insertable<RefundRecordRow> custom({
    Expression<String>? id,
    Expression<String>? orderId,
    Expression<String>? paymentLegId,
    Expression<String>? idempotencyKey,
    Expression<String>? currencyCode,
    Expression<int>? amountMinor,
    Expression<String>? reasonCode,
    Expression<String>? authorizedBySupervisorId,
    Expression<String>? gatewayRefundRef,
    Expression<int>? createdAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      if (paymentLegId != null) 'payment_leg_id': paymentLegId,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (reasonCode != null) 'reason_code': reasonCode,
      if (authorizedBySupervisorId != null) 'authorized_by_supervisor_id': authorizedBySupervisorId,
      if (gatewayRefundRef != null) 'gateway_refund_ref': gatewayRefundRef,
      if (createdAtServerMs != null) 'created_at_server_ms': createdAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RefundRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? orderId,
    Value<String?>? paymentLegId,
    Value<String>? idempotencyKey,
    Value<String>? currencyCode,
    Value<int>? amountMinor,
    Value<StructuredReasonCode>? reasonCode,
    Value<String>? authorizedBySupervisorId,
    Value<String?>? gatewayRefundRef,
    Value<int>? createdAtServerMs,
    Value<int>? rowid,
  }) {
    return RefundRecordsCompanion(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      currencyCode: currencyCode ?? this.currencyCode,
      amountMinor: amountMinor ?? this.amountMinor,
      reasonCode: reasonCode ?? this.reasonCode,
      authorizedBySupervisorId: authorizedBySupervisorId ?? this.authorizedBySupervisorId,
      gatewayRefundRef: gatewayRefundRef ?? this.gatewayRefundRef,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (paymentLegId.present) {
      map['payment_leg_id'] = Variable<String>(paymentLegId.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (reasonCode.present) {
      map['reason_code'] = Variable<String>(
        $RefundRecordsTable.$converterreasonCode.toSql(reasonCode.value),
      );
    }
    if (authorizedBySupervisorId.present) {
      map['authorized_by_supervisor_id'] = Variable<String>(authorizedBySupervisorId.value);
    }
    if (gatewayRefundRef.present) {
      map['gateway_refund_ref'] = Variable<String>(gatewayRefundRef.value);
    }
    if (createdAtServerMs.present) {
      map['created_at_server_ms'] = Variable<int>(createdAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RefundRecordsCompanion(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('reasonCode: $reasonCode, ')
          ..write('authorizedBySupervisorId: $authorizedBySupervisorId, ')
          ..write('gatewayRefundRef: $gatewayRefundRef, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OfflineQueueItemsTable extends OfflineQueueItems
    with TableInfo<$OfflineQueueItemsTable, OfflineQueueItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OfflineQueueItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentLegIdMeta = const VerificationMeta('paymentLegId');
  @override
  late final GeneratedColumn<String> paymentLegId = GeneratedColumn<String>(
    'payment_leg_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payment_legs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _maskedCardHashMeta = const VerificationMeta('maskedCardHash');
  @override
  late final GeneratedColumn<String> maskedCardHash = GeneratedColumn<String>(
    'masked_card_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _queuedAtMonotonicMsMeta = const VerificationMeta(
    'queuedAtMonotonicMs',
  );
  @override
  late final GeneratedColumn<int> queuedAtMonotonicMs = GeneratedColumn<int>(
    'queued_at_monotonic_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ttlMsMeta = const VerificationMeta('ttlMs');
  @override
  late final GeneratedColumn<int> ttlMs = GeneratedColumn<int>(
    'ttl_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta('retryCount');
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant<int>(0),
  );
  @override
  late final GeneratedColumnWithTypeConverter<OfflineReplayStatus, String> replayStatus =
      GeneratedColumn<String>(
        'replay_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<OfflineReplayStatus>($OfflineQueueItemsTable.$converterreplayStatus);
  static const VerificationMeta _lastErrorMeta = const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    paymentLegId,
    payloadJson,
    maskedCardHash,
    queuedAtMonotonicMs,
    ttlMs,
    retryCount,
    replayStatus,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'offline_queue_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfflineQueueItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payment_leg_id')) {
      context.handle(
        _paymentLegIdMeta,
        paymentLegId.isAcceptableOrUnknown(data['payment_leg_id']!, _paymentLegIdMeta),
      );
    } else if (isInserting) {
      context.missing(_paymentLegIdMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(data['payload_json']!, _payloadJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('masked_card_hash')) {
      context.handle(
        _maskedCardHashMeta,
        maskedCardHash.isAcceptableOrUnknown(data['masked_card_hash']!, _maskedCardHashMeta),
      );
    }
    if (data.containsKey('queued_at_monotonic_ms')) {
      context.handle(
        _queuedAtMonotonicMsMeta,
        queuedAtMonotonicMs.isAcceptableOrUnknown(
          data['queued_at_monotonic_ms']!,
          _queuedAtMonotonicMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_queuedAtMonotonicMsMeta);
    }
    if (data.containsKey('ttl_ms')) {
      context.handle(_ttlMsMeta, ttlMs.isAcceptableOrUnknown(data['ttl_ms']!, _ttlMsMeta));
    } else if (isInserting) {
      context.missing(_ttlMsMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OfflineQueueItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfflineQueueItemRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      paymentLegId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_leg_id'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      maskedCardHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}masked_card_hash'],
      ),
      queuedAtMonotonicMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}queued_at_monotonic_ms'],
      )!,
      ttlMs: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ttl_ms'])!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      replayStatus: $OfflineQueueItemsTable.$converterreplayStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}replay_status'],
        )!,
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $OfflineQueueItemsTable createAlias(String alias) {
    return $OfflineQueueItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<OfflineReplayStatus, String> $converterreplayStatus =
      offlineReplayStatusConverter;
}

class OfflineQueueItemRow extends DataClass implements Insertable<OfflineQueueItemRow> {
  final String id;
  final String paymentLegId;
  final String payloadJson;
  final String? maskedCardHash;
  final int queuedAtMonotonicMs;
  final int ttlMs;
  final int retryCount;
  final OfflineReplayStatus replayStatus;
  final String? lastError;
  const OfflineQueueItemRow({
    required this.id,
    required this.paymentLegId,
    required this.payloadJson,
    this.maskedCardHash,
    required this.queuedAtMonotonicMs,
    required this.ttlMs,
    required this.retryCount,
    required this.replayStatus,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payment_leg_id'] = Variable<String>(paymentLegId);
    map['payload_json'] = Variable<String>(payloadJson);
    if (!nullToAbsent || maskedCardHash != null) {
      map['masked_card_hash'] = Variable<String>(maskedCardHash);
    }
    map['queued_at_monotonic_ms'] = Variable<int>(queuedAtMonotonicMs);
    map['ttl_ms'] = Variable<int>(ttlMs);
    map['retry_count'] = Variable<int>(retryCount);
    {
      map['replay_status'] = Variable<String>(
        $OfflineQueueItemsTable.$converterreplayStatus.toSql(replayStatus),
      );
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  OfflineQueueItemsCompanion toCompanion(bool nullToAbsent) {
    return OfflineQueueItemsCompanion(
      id: Value(id),
      paymentLegId: Value(paymentLegId),
      payloadJson: Value(payloadJson),
      maskedCardHash: maskedCardHash == null && nullToAbsent
          ? const Value.absent()
          : Value(maskedCardHash),
      queuedAtMonotonicMs: Value(queuedAtMonotonicMs),
      ttlMs: Value(ttlMs),
      retryCount: Value(retryCount),
      replayStatus: Value(replayStatus),
      lastError: lastError == null && nullToAbsent ? const Value.absent() : Value(lastError),
    );
  }

  factory OfflineQueueItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfflineQueueItemRow(
      id: serializer.fromJson<String>(json['id']),
      paymentLegId: serializer.fromJson<String>(json['paymentLegId']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      maskedCardHash: serializer.fromJson<String?>(json['maskedCardHash']),
      queuedAtMonotonicMs: serializer.fromJson<int>(json['queuedAtMonotonicMs']),
      ttlMs: serializer.fromJson<int>(json['ttlMs']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      replayStatus: serializer.fromJson<OfflineReplayStatus>(json['replayStatus']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'paymentLegId': serializer.toJson<String>(paymentLegId),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'maskedCardHash': serializer.toJson<String?>(maskedCardHash),
      'queuedAtMonotonicMs': serializer.toJson<int>(queuedAtMonotonicMs),
      'ttlMs': serializer.toJson<int>(ttlMs),
      'retryCount': serializer.toJson<int>(retryCount),
      'replayStatus': serializer.toJson<OfflineReplayStatus>(replayStatus),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  OfflineQueueItemRow copyWith({
    String? id,
    String? paymentLegId,
    String? payloadJson,
    Value<String?> maskedCardHash = const Value.absent(),
    int? queuedAtMonotonicMs,
    int? ttlMs,
    int? retryCount,
    OfflineReplayStatus? replayStatus,
    Value<String?> lastError = const Value.absent(),
  }) => OfflineQueueItemRow(
    id: id ?? this.id,
    paymentLegId: paymentLegId ?? this.paymentLegId,
    payloadJson: payloadJson ?? this.payloadJson,
    maskedCardHash: maskedCardHash.present ? maskedCardHash.value : this.maskedCardHash,
    queuedAtMonotonicMs: queuedAtMonotonicMs ?? this.queuedAtMonotonicMs,
    ttlMs: ttlMs ?? this.ttlMs,
    retryCount: retryCount ?? this.retryCount,
    replayStatus: replayStatus ?? this.replayStatus,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  OfflineQueueItemRow copyWithCompanion(OfflineQueueItemsCompanion data) {
    return OfflineQueueItemRow(
      id: data.id.present ? data.id.value : this.id,
      paymentLegId: data.paymentLegId.present ? data.paymentLegId.value : this.paymentLegId,
      payloadJson: data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      maskedCardHash: data.maskedCardHash.present ? data.maskedCardHash.value : this.maskedCardHash,
      queuedAtMonotonicMs: data.queuedAtMonotonicMs.present
          ? data.queuedAtMonotonicMs.value
          : this.queuedAtMonotonicMs,
      ttlMs: data.ttlMs.present ? data.ttlMs.value : this.ttlMs,
      retryCount: data.retryCount.present ? data.retryCount.value : this.retryCount,
      replayStatus: data.replayStatus.present ? data.replayStatus.value : this.replayStatus,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfflineQueueItemRow(')
          ..write('id: $id, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('maskedCardHash: $maskedCardHash, ')
          ..write('queuedAtMonotonicMs: $queuedAtMonotonicMs, ')
          ..write('ttlMs: $ttlMs, ')
          ..write('retryCount: $retryCount, ')
          ..write('replayStatus: $replayStatus, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    paymentLegId,
    payloadJson,
    maskedCardHash,
    queuedAtMonotonicMs,
    ttlMs,
    retryCount,
    replayStatus,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfflineQueueItemRow &&
          other.id == this.id &&
          other.paymentLegId == this.paymentLegId &&
          other.payloadJson == this.payloadJson &&
          other.maskedCardHash == this.maskedCardHash &&
          other.queuedAtMonotonicMs == this.queuedAtMonotonicMs &&
          other.ttlMs == this.ttlMs &&
          other.retryCount == this.retryCount &&
          other.replayStatus == this.replayStatus &&
          other.lastError == this.lastError);
}

class OfflineQueueItemsCompanion extends UpdateCompanion<OfflineQueueItemRow> {
  final Value<String> id;
  final Value<String> paymentLegId;
  final Value<String> payloadJson;
  final Value<String?> maskedCardHash;
  final Value<int> queuedAtMonotonicMs;
  final Value<int> ttlMs;
  final Value<int> retryCount;
  final Value<OfflineReplayStatus> replayStatus;
  final Value<String?> lastError;
  final Value<int> rowid;
  const OfflineQueueItemsCompanion({
    this.id = const Value.absent(),
    this.paymentLegId = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.maskedCardHash = const Value.absent(),
    this.queuedAtMonotonicMs = const Value.absent(),
    this.ttlMs = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.replayStatus = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OfflineQueueItemsCompanion.insert({
    required String id,
    required String paymentLegId,
    required String payloadJson,
    this.maskedCardHash = const Value.absent(),
    required int queuedAtMonotonicMs,
    required int ttlMs,
    this.retryCount = const Value.absent(),
    required OfflineReplayStatus replayStatus,
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       paymentLegId = Value(paymentLegId),
       payloadJson = Value(payloadJson),
       queuedAtMonotonicMs = Value(queuedAtMonotonicMs),
       ttlMs = Value(ttlMs),
       replayStatus = Value(replayStatus);
  static Insertable<OfflineQueueItemRow> custom({
    Expression<String>? id,
    Expression<String>? paymentLegId,
    Expression<String>? payloadJson,
    Expression<String>? maskedCardHash,
    Expression<int>? queuedAtMonotonicMs,
    Expression<int>? ttlMs,
    Expression<int>? retryCount,
    Expression<String>? replayStatus,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (paymentLegId != null) 'payment_leg_id': paymentLegId,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (maskedCardHash != null) 'masked_card_hash': maskedCardHash,
      if (queuedAtMonotonicMs != null) 'queued_at_monotonic_ms': queuedAtMonotonicMs,
      if (ttlMs != null) 'ttl_ms': ttlMs,
      if (retryCount != null) 'retry_count': retryCount,
      if (replayStatus != null) 'replay_status': replayStatus,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OfflineQueueItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? paymentLegId,
    Value<String>? payloadJson,
    Value<String?>? maskedCardHash,
    Value<int>? queuedAtMonotonicMs,
    Value<int>? ttlMs,
    Value<int>? retryCount,
    Value<OfflineReplayStatus>? replayStatus,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return OfflineQueueItemsCompanion(
      id: id ?? this.id,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      payloadJson: payloadJson ?? this.payloadJson,
      maskedCardHash: maskedCardHash ?? this.maskedCardHash,
      queuedAtMonotonicMs: queuedAtMonotonicMs ?? this.queuedAtMonotonicMs,
      ttlMs: ttlMs ?? this.ttlMs,
      retryCount: retryCount ?? this.retryCount,
      replayStatus: replayStatus ?? this.replayStatus,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (paymentLegId.present) {
      map['payment_leg_id'] = Variable<String>(paymentLegId.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (maskedCardHash.present) {
      map['masked_card_hash'] = Variable<String>(maskedCardHash.value);
    }
    if (queuedAtMonotonicMs.present) {
      map['queued_at_monotonic_ms'] = Variable<int>(queuedAtMonotonicMs.value);
    }
    if (ttlMs.present) {
      map['ttl_ms'] = Variable<int>(ttlMs.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (replayStatus.present) {
      map['replay_status'] = Variable<String>(
        $OfflineQueueItemsTable.$converterreplayStatus.toSql(replayStatus.value),
      );
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfflineQueueItemsCompanion(')
          ..write('id: $id, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('maskedCardHash: $maskedCardHash, ')
          ..write('queuedAtMonotonicMs: $queuedAtMonotonicMs, ')
          ..write('ttlMs: $ttlMs, ')
          ..write('retryCount: $retryCount, ')
          ..write('replayStatus: $replayStatus, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExceptionEventsTable extends ExceptionEvents
    with TableInfo<$ExceptionEventsTable, ExceptionEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExceptionEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ExceptionType, String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<ExceptionType>($ExceptionEventsTable.$convertertype);
  static const VerificationMeta _orderIdMeta = const VerificationMeta('orderId');
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES orders (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _paymentLegIdMeta = const VerificationMeta('paymentLegId');
  @override
  late final GeneratedColumn<String> paymentLegId = GeneratedColumn<String>(
    'payment_leg_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payment_legs (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _gatewayRefMeta = const VerificationMeta('gatewayRef');
  @override
  late final GeneratedColumn<String> gatewayRef = GeneratedColumn<String>(
    'gateway_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta('amountMinor');
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latencyDeltaMsMeta = const VerificationMeta('latencyDeltaMs');
  @override
  late final GeneratedColumn<int> latencyDeltaMs = GeneratedColumn<int>(
    'latency_delta_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ExceptionStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ExceptionStatus>($ExceptionEventsTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<StructuredReasonCode?, String> reasonCode =
      GeneratedColumn<String>(
        'reason_code',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<StructuredReasonCode?>($ExceptionEventsTable.$converterreasonCoden);
  static const VerificationMeta _resolvedBySupervisorIdMeta = const VerificationMeta(
    'resolvedBySupervisorId',
  );
  @override
  late final GeneratedColumn<String> resolvedBySupervisorId = GeneratedColumn<String>(
    'resolved_by_supervisor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtServerMsMeta = const VerificationMeta(
    'createdAtServerMs',
  );
  @override
  late final GeneratedColumn<int> createdAtServerMs = GeneratedColumn<int>(
    'created_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resolvedAtServerMsMeta = const VerificationMeta(
    'resolvedAtServerMs',
  );
  @override
  late final GeneratedColumn<int> resolvedAtServerMs = GeneratedColumn<int>(
    'resolved_at_server_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    orderId,
    paymentLegId,
    gatewayRef,
    currencyCode,
    amountMinor,
    latencyDeltaMs,
    status,
    reasonCode,
    resolvedBySupervisorId,
    createdAtServerMs,
    resolvedAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exception_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExceptionEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(_orderIdMeta, orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta));
    }
    if (data.containsKey('payment_leg_id')) {
      context.handle(
        _paymentLegIdMeta,
        paymentLegId.isAcceptableOrUnknown(data['payment_leg_id']!, _paymentLegIdMeta),
      );
    }
    if (data.containsKey('gateway_ref')) {
      context.handle(
        _gatewayRefMeta,
        gatewayRef.isAcceptableOrUnknown(data['gateway_ref']!, _gatewayRefMeta),
      );
    } else if (isInserting) {
      context.missing(_gatewayRefMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(data['amount_minor']!, _amountMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('latency_delta_ms')) {
      context.handle(
        _latencyDeltaMsMeta,
        latencyDeltaMs.isAcceptableOrUnknown(data['latency_delta_ms']!, _latencyDeltaMsMeta),
      );
    }
    if (data.containsKey('resolved_by_supervisor_id')) {
      context.handle(
        _resolvedBySupervisorIdMeta,
        resolvedBySupervisorId.isAcceptableOrUnknown(
          data['resolved_by_supervisor_id']!,
          _resolvedBySupervisorIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at_server_ms')) {
      context.handle(
        _createdAtServerMsMeta,
        createdAtServerMs.isAcceptableOrUnknown(
          data['created_at_server_ms']!,
          _createdAtServerMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtServerMsMeta);
    }
    if (data.containsKey('resolved_at_server_ms')) {
      context.handle(
        _resolvedAtServerMsMeta,
        resolvedAtServerMs.isAcceptableOrUnknown(
          data['resolved_at_server_ms']!,
          _resolvedAtServerMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExceptionEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExceptionEventRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      type: $ExceptionEventsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      ),
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      ),
      paymentLegId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_leg_id'],
      ),
      gatewayRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gateway_ref'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      latencyDeltaMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_delta_ms'],
      ),
      status: $ExceptionEventsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      reasonCode: $ExceptionEventsTable.$converterreasonCoden.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason_code'],
        ),
      ),
      resolvedBySupervisorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resolved_by_supervisor_id'],
      ),
      createdAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_server_ms'],
      )!,
      resolvedAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resolved_at_server_ms'],
      ),
    );
  }

  @override
  $ExceptionEventsTable createAlias(String alias) {
    return $ExceptionEventsTable(attachedDatabase, alias);
  }

  static TypeConverter<ExceptionType, String> $convertertype = exceptionTypeConverter;
  static TypeConverter<ExceptionStatus, String> $converterstatus = exceptionStatusConverter;
  static TypeConverter<StructuredReasonCode, String> $converterreasonCode = reasonCodeConverter;
  static TypeConverter<StructuredReasonCode?, String?> $converterreasonCoden =
      NullAwareTypeConverter.wrap($converterreasonCode);
}

class ExceptionEventRow extends DataClass implements Insertable<ExceptionEventRow> {
  final String id;
  final ExceptionType type;
  final String? orderId;
  final String? paymentLegId;
  final String gatewayRef;
  final String currencyCode;
  final int amountMinor;
  final int? latencyDeltaMs;
  final ExceptionStatus status;
  final StructuredReasonCode? reasonCode;
  final String? resolvedBySupervisorId;
  final int createdAtServerMs;
  final int? resolvedAtServerMs;
  const ExceptionEventRow({
    required this.id,
    required this.type,
    this.orderId,
    this.paymentLegId,
    required this.gatewayRef,
    required this.currencyCode,
    required this.amountMinor,
    this.latencyDeltaMs,
    required this.status,
    this.reasonCode,
    this.resolvedBySupervisorId,
    required this.createdAtServerMs,
    this.resolvedAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['type'] = Variable<String>($ExceptionEventsTable.$convertertype.toSql(type));
    }
    if (!nullToAbsent || orderId != null) {
      map['order_id'] = Variable<String>(orderId);
    }
    if (!nullToAbsent || paymentLegId != null) {
      map['payment_leg_id'] = Variable<String>(paymentLegId);
    }
    map['gateway_ref'] = Variable<String>(gatewayRef);
    map['currency_code'] = Variable<String>(currencyCode);
    map['amount_minor'] = Variable<int>(amountMinor);
    if (!nullToAbsent || latencyDeltaMs != null) {
      map['latency_delta_ms'] = Variable<int>(latencyDeltaMs);
    }
    {
      map['status'] = Variable<String>($ExceptionEventsTable.$converterstatus.toSql(status));
    }
    if (!nullToAbsent || reasonCode != null) {
      map['reason_code'] = Variable<String>(
        $ExceptionEventsTable.$converterreasonCoden.toSql(reasonCode),
      );
    }
    if (!nullToAbsent || resolvedBySupervisorId != null) {
      map['resolved_by_supervisor_id'] = Variable<String>(resolvedBySupervisorId);
    }
    map['created_at_server_ms'] = Variable<int>(createdAtServerMs);
    if (!nullToAbsent || resolvedAtServerMs != null) {
      map['resolved_at_server_ms'] = Variable<int>(resolvedAtServerMs);
    }
    return map;
  }

  ExceptionEventsCompanion toCompanion(bool nullToAbsent) {
    return ExceptionEventsCompanion(
      id: Value(id),
      type: Value(type),
      orderId: orderId == null && nullToAbsent ? const Value.absent() : Value(orderId),
      paymentLegId: paymentLegId == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentLegId),
      gatewayRef: Value(gatewayRef),
      currencyCode: Value(currencyCode),
      amountMinor: Value(amountMinor),
      latencyDeltaMs: latencyDeltaMs == null && nullToAbsent
          ? const Value.absent()
          : Value(latencyDeltaMs),
      status: Value(status),
      reasonCode: reasonCode == null && nullToAbsent ? const Value.absent() : Value(reasonCode),
      resolvedBySupervisorId: resolvedBySupervisorId == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedBySupervisorId),
      createdAtServerMs: Value(createdAtServerMs),
      resolvedAtServerMs: resolvedAtServerMs == null && nullToAbsent
          ? const Value.absent()
          : Value(resolvedAtServerMs),
    );
  }

  factory ExceptionEventRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExceptionEventRow(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<ExceptionType>(json['type']),
      orderId: serializer.fromJson<String?>(json['orderId']),
      paymentLegId: serializer.fromJson<String?>(json['paymentLegId']),
      gatewayRef: serializer.fromJson<String>(json['gatewayRef']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      latencyDeltaMs: serializer.fromJson<int?>(json['latencyDeltaMs']),
      status: serializer.fromJson<ExceptionStatus>(json['status']),
      reasonCode: serializer.fromJson<StructuredReasonCode?>(json['reasonCode']),
      resolvedBySupervisorId: serializer.fromJson<String?>(json['resolvedBySupervisorId']),
      createdAtServerMs: serializer.fromJson<int>(json['createdAtServerMs']),
      resolvedAtServerMs: serializer.fromJson<int?>(json['resolvedAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<ExceptionType>(type),
      'orderId': serializer.toJson<String?>(orderId),
      'paymentLegId': serializer.toJson<String?>(paymentLegId),
      'gatewayRef': serializer.toJson<String>(gatewayRef),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'latencyDeltaMs': serializer.toJson<int?>(latencyDeltaMs),
      'status': serializer.toJson<ExceptionStatus>(status),
      'reasonCode': serializer.toJson<StructuredReasonCode?>(reasonCode),
      'resolvedBySupervisorId': serializer.toJson<String?>(resolvedBySupervisorId),
      'createdAtServerMs': serializer.toJson<int>(createdAtServerMs),
      'resolvedAtServerMs': serializer.toJson<int?>(resolvedAtServerMs),
    };
  }

  ExceptionEventRow copyWith({
    String? id,
    ExceptionType? type,
    Value<String?> orderId = const Value.absent(),
    Value<String?> paymentLegId = const Value.absent(),
    String? gatewayRef,
    String? currencyCode,
    int? amountMinor,
    Value<int?> latencyDeltaMs = const Value.absent(),
    ExceptionStatus? status,
    Value<StructuredReasonCode?> reasonCode = const Value.absent(),
    Value<String?> resolvedBySupervisorId = const Value.absent(),
    int? createdAtServerMs,
    Value<int?> resolvedAtServerMs = const Value.absent(),
  }) => ExceptionEventRow(
    id: id ?? this.id,
    type: type ?? this.type,
    orderId: orderId.present ? orderId.value : this.orderId,
    paymentLegId: paymentLegId.present ? paymentLegId.value : this.paymentLegId,
    gatewayRef: gatewayRef ?? this.gatewayRef,
    currencyCode: currencyCode ?? this.currencyCode,
    amountMinor: amountMinor ?? this.amountMinor,
    latencyDeltaMs: latencyDeltaMs.present ? latencyDeltaMs.value : this.latencyDeltaMs,
    status: status ?? this.status,
    reasonCode: reasonCode.present ? reasonCode.value : this.reasonCode,
    resolvedBySupervisorId: resolvedBySupervisorId.present
        ? resolvedBySupervisorId.value
        : this.resolvedBySupervisorId,
    createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
    resolvedAtServerMs: resolvedAtServerMs.present
        ? resolvedAtServerMs.value
        : this.resolvedAtServerMs,
  );
  ExceptionEventRow copyWithCompanion(ExceptionEventsCompanion data) {
    return ExceptionEventRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      paymentLegId: data.paymentLegId.present ? data.paymentLegId.value : this.paymentLegId,
      gatewayRef: data.gatewayRef.present ? data.gatewayRef.value : this.gatewayRef,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      amountMinor: data.amountMinor.present ? data.amountMinor.value : this.amountMinor,
      latencyDeltaMs: data.latencyDeltaMs.present ? data.latencyDeltaMs.value : this.latencyDeltaMs,
      status: data.status.present ? data.status.value : this.status,
      reasonCode: data.reasonCode.present ? data.reasonCode.value : this.reasonCode,
      resolvedBySupervisorId: data.resolvedBySupervisorId.present
          ? data.resolvedBySupervisorId.value
          : this.resolvedBySupervisorId,
      createdAtServerMs: data.createdAtServerMs.present
          ? data.createdAtServerMs.value
          : this.createdAtServerMs,
      resolvedAtServerMs: data.resolvedAtServerMs.present
          ? data.resolvedAtServerMs.value
          : this.resolvedAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExceptionEventRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('orderId: $orderId, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('gatewayRef: $gatewayRef, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('latencyDeltaMs: $latencyDeltaMs, ')
          ..write('status: $status, ')
          ..write('reasonCode: $reasonCode, ')
          ..write('resolvedBySupervisorId: $resolvedBySupervisorId, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('resolvedAtServerMs: $resolvedAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    orderId,
    paymentLegId,
    gatewayRef,
    currencyCode,
    amountMinor,
    latencyDeltaMs,
    status,
    reasonCode,
    resolvedBySupervisorId,
    createdAtServerMs,
    resolvedAtServerMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExceptionEventRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.orderId == this.orderId &&
          other.paymentLegId == this.paymentLegId &&
          other.gatewayRef == this.gatewayRef &&
          other.currencyCode == this.currencyCode &&
          other.amountMinor == this.amountMinor &&
          other.latencyDeltaMs == this.latencyDeltaMs &&
          other.status == this.status &&
          other.reasonCode == this.reasonCode &&
          other.resolvedBySupervisorId == this.resolvedBySupervisorId &&
          other.createdAtServerMs == this.createdAtServerMs &&
          other.resolvedAtServerMs == this.resolvedAtServerMs);
}

class ExceptionEventsCompanion extends UpdateCompanion<ExceptionEventRow> {
  final Value<String> id;
  final Value<ExceptionType> type;
  final Value<String?> orderId;
  final Value<String?> paymentLegId;
  final Value<String> gatewayRef;
  final Value<String> currencyCode;
  final Value<int> amountMinor;
  final Value<int?> latencyDeltaMs;
  final Value<ExceptionStatus> status;
  final Value<StructuredReasonCode?> reasonCode;
  final Value<String?> resolvedBySupervisorId;
  final Value<int> createdAtServerMs;
  final Value<int?> resolvedAtServerMs;
  final Value<int> rowid;
  const ExceptionEventsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.orderId = const Value.absent(),
    this.paymentLegId = const Value.absent(),
    this.gatewayRef = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.latencyDeltaMs = const Value.absent(),
    this.status = const Value.absent(),
    this.reasonCode = const Value.absent(),
    this.resolvedBySupervisorId = const Value.absent(),
    this.createdAtServerMs = const Value.absent(),
    this.resolvedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExceptionEventsCompanion.insert({
    required String id,
    required ExceptionType type,
    this.orderId = const Value.absent(),
    this.paymentLegId = const Value.absent(),
    required String gatewayRef,
    required String currencyCode,
    required int amountMinor,
    this.latencyDeltaMs = const Value.absent(),
    required ExceptionStatus status,
    this.reasonCode = const Value.absent(),
    this.resolvedBySupervisorId = const Value.absent(),
    required int createdAtServerMs,
    this.resolvedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       gatewayRef = Value(gatewayRef),
       currencyCode = Value(currencyCode),
       amountMinor = Value(amountMinor),
       status = Value(status),
       createdAtServerMs = Value(createdAtServerMs);
  static Insertable<ExceptionEventRow> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? orderId,
    Expression<String>? paymentLegId,
    Expression<String>? gatewayRef,
    Expression<String>? currencyCode,
    Expression<int>? amountMinor,
    Expression<int>? latencyDeltaMs,
    Expression<String>? status,
    Expression<String>? reasonCode,
    Expression<String>? resolvedBySupervisorId,
    Expression<int>? createdAtServerMs,
    Expression<int>? resolvedAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (orderId != null) 'order_id': orderId,
      if (paymentLegId != null) 'payment_leg_id': paymentLegId,
      if (gatewayRef != null) 'gateway_ref': gatewayRef,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (latencyDeltaMs != null) 'latency_delta_ms': latencyDeltaMs,
      if (status != null) 'status': status,
      if (reasonCode != null) 'reason_code': reasonCode,
      if (resolvedBySupervisorId != null) 'resolved_by_supervisor_id': resolvedBySupervisorId,
      if (createdAtServerMs != null) 'created_at_server_ms': createdAtServerMs,
      if (resolvedAtServerMs != null) 'resolved_at_server_ms': resolvedAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExceptionEventsCompanion copyWith({
    Value<String>? id,
    Value<ExceptionType>? type,
    Value<String?>? orderId,
    Value<String?>? paymentLegId,
    Value<String>? gatewayRef,
    Value<String>? currencyCode,
    Value<int>? amountMinor,
    Value<int?>? latencyDeltaMs,
    Value<ExceptionStatus>? status,
    Value<StructuredReasonCode?>? reasonCode,
    Value<String?>? resolvedBySupervisorId,
    Value<int>? createdAtServerMs,
    Value<int?>? resolvedAtServerMs,
    Value<int>? rowid,
  }) {
    return ExceptionEventsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      orderId: orderId ?? this.orderId,
      paymentLegId: paymentLegId ?? this.paymentLegId,
      gatewayRef: gatewayRef ?? this.gatewayRef,
      currencyCode: currencyCode ?? this.currencyCode,
      amountMinor: amountMinor ?? this.amountMinor,
      latencyDeltaMs: latencyDeltaMs ?? this.latencyDeltaMs,
      status: status ?? this.status,
      reasonCode: reasonCode ?? this.reasonCode,
      resolvedBySupervisorId: resolvedBySupervisorId ?? this.resolvedBySupervisorId,
      createdAtServerMs: createdAtServerMs ?? this.createdAtServerMs,
      resolvedAtServerMs: resolvedAtServerMs ?? this.resolvedAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>($ExceptionEventsTable.$convertertype.toSql(type.value));
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (paymentLegId.present) {
      map['payment_leg_id'] = Variable<String>(paymentLegId.value);
    }
    if (gatewayRef.present) {
      map['gateway_ref'] = Variable<String>(gatewayRef.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (latencyDeltaMs.present) {
      map['latency_delta_ms'] = Variable<int>(latencyDeltaMs.value);
    }
    if (status.present) {
      map['status'] = Variable<String>($ExceptionEventsTable.$converterstatus.toSql(status.value));
    }
    if (reasonCode.present) {
      map['reason_code'] = Variable<String>(
        $ExceptionEventsTable.$converterreasonCoden.toSql(reasonCode.value),
      );
    }
    if (resolvedBySupervisorId.present) {
      map['resolved_by_supervisor_id'] = Variable<String>(resolvedBySupervisorId.value);
    }
    if (createdAtServerMs.present) {
      map['created_at_server_ms'] = Variable<int>(createdAtServerMs.value);
    }
    if (resolvedAtServerMs.present) {
      map['resolved_at_server_ms'] = Variable<int>(resolvedAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExceptionEventsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('orderId: $orderId, ')
          ..write('paymentLegId: $paymentLegId, ')
          ..write('gatewayRef: $gatewayRef, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('latencyDeltaMs: $latencyDeltaMs, ')
          ..write('status: $status, ')
          ..write('reasonCode: $reasonCode, ')
          ..write('resolvedBySupervisorId: $resolvedBySupervisorId, ')
          ..write('createdAtServerMs: $createdAtServerMs, ')
          ..write('resolvedAtServerMs: $resolvedAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EodReconciliationsTable extends EodReconciliations
    with TableInfo<$EodReconciliationsTable, EodReconciliationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EodReconciliationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftIdMeta = const VerificationMeta('shiftId');
  @override
  late final GeneratedColumn<String> shiftId = GeneratedColumn<String>(
    'shift_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shift_sessions (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _batchNumberMeta = const VerificationMeta('batchNumber');
  @override
  late final GeneratedColumn<int> batchNumber = GeneratedColumn<int>(
    'batch_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyCodeMeta = const VerificationMeta('currencyCode');
  @override
  late final GeneratedColumn<String> currencyCode = GeneratedColumn<String>(
    'currency_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currencies (code) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _cardWalTotalMinorMeta = const VerificationMeta(
    'cardWalTotalMinor',
  );
  @override
  late final GeneratedColumn<int> cardWalTotalMinor = GeneratedColumn<int>(
    'card_wal_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardEdcTotalMinorMeta = const VerificationMeta(
    'cardEdcTotalMinor',
  );
  @override
  late final GeneratedColumn<int> cardEdcTotalMinor = GeneratedColumn<int>(
    'card_edc_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardAcquirerTotalMinorMeta = const VerificationMeta(
    'cardAcquirerTotalMinor',
  );
  @override
  late final GeneratedColumn<int> cardAcquirerTotalMinor = GeneratedColumn<int>(
    'card_acquirer_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cardVarianceMinorMeta = const VerificationMeta(
    'cardVarianceMinor',
  );
  @override
  late final GeneratedColumn<int> cardVarianceMinor = GeneratedColumn<int>(
    'card_variance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qrisWalletWalTotalMinorMeta = const VerificationMeta(
    'qrisWalletWalTotalMinor',
  );
  @override
  late final GeneratedColumn<int> qrisWalletWalTotalMinor = GeneratedColumn<int>(
    'qris_wallet_wal_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qrisWalletAcquirerTotalMinorMeta = const VerificationMeta(
    'qrisWalletAcquirerTotalMinor',
  );
  @override
  late final GeneratedColumn<int> qrisWalletAcquirerTotalMinor = GeneratedColumn<int>(
    'qris_wallet_acquirer_total_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qrisWalletVarianceMinorMeta = const VerificationMeta(
    'qrisWalletVarianceMinor',
  );
  @override
  late final GeneratedColumn<int> qrisWalletVarianceMinor = GeneratedColumn<int>(
    'qris_wallet_variance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedCashMinorMeta = const VerificationMeta(
    'expectedCashMinor',
  );
  @override
  late final GeneratedColumn<int> expectedCashMinor = GeneratedColumn<int>(
    'expected_cash_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countedCashMinorMeta = const VerificationMeta('countedCashMinor');
  @override
  late final GeneratedColumn<int> countedCashMinor = GeneratedColumn<int>(
    'counted_cash_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cashVarianceMinorMeta = const VerificationMeta(
    'cashVarianceMinor',
  );
  @override
  late final GeneratedColumn<int> cashVarianceMinor = GeneratedColumn<int>(
    'cash_variance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<StructuredReasonCode?, String> overrideReasonCode =
      GeneratedColumn<String>(
        'override_reason_code',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<StructuredReasonCode?>(
        $EodReconciliationsTable.$converteroverrideReasonCoden,
      );
  static const VerificationMeta _approvedBySupervisorIdMeta = const VerificationMeta(
    'approvedBySupervisorId',
  );
  @override
  late final GeneratedColumn<String> approvedBySupervisorId = GeneratedColumn<String>(
    'approved_by_supervisor_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _auditPackHashMeta = const VerificationMeta('auditPackHash');
  @override
  late final GeneratedColumn<String> auditPackHash = GeneratedColumn<String>(
    'audit_pack_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closedAtServerMsMeta = const VerificationMeta('closedAtServerMs');
  @override
  late final GeneratedColumn<int> closedAtServerMs = GeneratedColumn<int>(
    'closed_at_server_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shiftId,
    batchNumber,
    currencyCode,
    cardWalTotalMinor,
    cardEdcTotalMinor,
    cardAcquirerTotalMinor,
    cardVarianceMinor,
    qrisWalletWalTotalMinor,
    qrisWalletAcquirerTotalMinor,
    qrisWalletVarianceMinor,
    expectedCashMinor,
    countedCashMinor,
    cashVarianceMinor,
    overrideReasonCode,
    approvedBySupervisorId,
    auditPackHash,
    closedAtServerMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'eod_reconciliations';
  @override
  VerificationContext validateIntegrity(
    Insertable<EodReconciliationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shift_id')) {
      context.handle(_shiftIdMeta, shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta));
    } else if (isInserting) {
      context.missing(_shiftIdMeta);
    }
    if (data.containsKey('batch_number')) {
      context.handle(
        _batchNumberMeta,
        batchNumber.isAcceptableOrUnknown(data['batch_number']!, _batchNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_batchNumberMeta);
    }
    if (data.containsKey('currency_code')) {
      context.handle(
        _currencyCodeMeta,
        currencyCode.isAcceptableOrUnknown(data['currency_code']!, _currencyCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyCodeMeta);
    }
    if (data.containsKey('card_wal_total_minor')) {
      context.handle(
        _cardWalTotalMinorMeta,
        cardWalTotalMinor.isAcceptableOrUnknown(
          data['card_wal_total_minor']!,
          _cardWalTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cardWalTotalMinorMeta);
    }
    if (data.containsKey('card_edc_total_minor')) {
      context.handle(
        _cardEdcTotalMinorMeta,
        cardEdcTotalMinor.isAcceptableOrUnknown(
          data['card_edc_total_minor']!,
          _cardEdcTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cardEdcTotalMinorMeta);
    }
    if (data.containsKey('card_acquirer_total_minor')) {
      context.handle(
        _cardAcquirerTotalMinorMeta,
        cardAcquirerTotalMinor.isAcceptableOrUnknown(
          data['card_acquirer_total_minor']!,
          _cardAcquirerTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cardAcquirerTotalMinorMeta);
    }
    if (data.containsKey('card_variance_minor')) {
      context.handle(
        _cardVarianceMinorMeta,
        cardVarianceMinor.isAcceptableOrUnknown(
          data['card_variance_minor']!,
          _cardVarianceMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cardVarianceMinorMeta);
    }
    if (data.containsKey('qris_wallet_wal_total_minor')) {
      context.handle(
        _qrisWalletWalTotalMinorMeta,
        qrisWalletWalTotalMinor.isAcceptableOrUnknown(
          data['qris_wallet_wal_total_minor']!,
          _qrisWalletWalTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_qrisWalletWalTotalMinorMeta);
    }
    if (data.containsKey('qris_wallet_acquirer_total_minor')) {
      context.handle(
        _qrisWalletAcquirerTotalMinorMeta,
        qrisWalletAcquirerTotalMinor.isAcceptableOrUnknown(
          data['qris_wallet_acquirer_total_minor']!,
          _qrisWalletAcquirerTotalMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_qrisWalletAcquirerTotalMinorMeta);
    }
    if (data.containsKey('qris_wallet_variance_minor')) {
      context.handle(
        _qrisWalletVarianceMinorMeta,
        qrisWalletVarianceMinor.isAcceptableOrUnknown(
          data['qris_wallet_variance_minor']!,
          _qrisWalletVarianceMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_qrisWalletVarianceMinorMeta);
    }
    if (data.containsKey('expected_cash_minor')) {
      context.handle(
        _expectedCashMinorMeta,
        expectedCashMinor.isAcceptableOrUnknown(
          data['expected_cash_minor']!,
          _expectedCashMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedCashMinorMeta);
    }
    if (data.containsKey('counted_cash_minor')) {
      context.handle(
        _countedCashMinorMeta,
        countedCashMinor.isAcceptableOrUnknown(data['counted_cash_minor']!, _countedCashMinorMeta),
      );
    } else if (isInserting) {
      context.missing(_countedCashMinorMeta);
    }
    if (data.containsKey('cash_variance_minor')) {
      context.handle(
        _cashVarianceMinorMeta,
        cashVarianceMinor.isAcceptableOrUnknown(
          data['cash_variance_minor']!,
          _cashVarianceMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cashVarianceMinorMeta);
    }
    if (data.containsKey('approved_by_supervisor_id')) {
      context.handle(
        _approvedBySupervisorIdMeta,
        approvedBySupervisorId.isAcceptableOrUnknown(
          data['approved_by_supervisor_id']!,
          _approvedBySupervisorIdMeta,
        ),
      );
    }
    if (data.containsKey('audit_pack_hash')) {
      context.handle(
        _auditPackHashMeta,
        auditPackHash.isAcceptableOrUnknown(data['audit_pack_hash']!, _auditPackHashMeta),
      );
    } else if (isInserting) {
      context.missing(_auditPackHashMeta);
    }
    if (data.containsKey('closed_at_server_ms')) {
      context.handle(
        _closedAtServerMsMeta,
        closedAtServerMs.isAcceptableOrUnknown(data['closed_at_server_ms']!, _closedAtServerMsMeta),
      );
    } else if (isInserting) {
      context.missing(_closedAtServerMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EodReconciliationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EodReconciliationRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      shiftId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shift_id'],
      )!,
      batchNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}batch_number'],
      )!,
      currencyCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_code'],
      )!,
      cardWalTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}card_wal_total_minor'],
      )!,
      cardEdcTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}card_edc_total_minor'],
      )!,
      cardAcquirerTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}card_acquirer_total_minor'],
      )!,
      cardVarianceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}card_variance_minor'],
      )!,
      qrisWalletWalTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qris_wallet_wal_total_minor'],
      )!,
      qrisWalletAcquirerTotalMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qris_wallet_acquirer_total_minor'],
      )!,
      qrisWalletVarianceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qris_wallet_variance_minor'],
      )!,
      expectedCashMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_cash_minor'],
      )!,
      countedCashMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counted_cash_minor'],
      )!,
      cashVarianceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_variance_minor'],
      )!,
      overrideReasonCode: $EodReconciliationsTable.$converteroverrideReasonCoden.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}override_reason_code'],
        ),
      ),
      approvedBySupervisorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}approved_by_supervisor_id'],
      ),
      auditPackHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audit_pack_hash'],
      )!,
      closedAtServerMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closed_at_server_ms'],
      )!,
    );
  }

  @override
  $EodReconciliationsTable createAlias(String alias) {
    return $EodReconciliationsTable(attachedDatabase, alias);
  }

  static TypeConverter<StructuredReasonCode, String> $converteroverrideReasonCode =
      reasonCodeConverter;
  static TypeConverter<StructuredReasonCode?, String?> $converteroverrideReasonCoden =
      NullAwareTypeConverter.wrap($converteroverrideReasonCode);
}

class EodReconciliationRow extends DataClass implements Insertable<EodReconciliationRow> {
  final String id;
  final String shiftId;
  final int batchNumber;
  final String currencyCode;
  final int cardWalTotalMinor;
  final int cardEdcTotalMinor;
  final int cardAcquirerTotalMinor;
  final int cardVarianceMinor;
  final int qrisWalletWalTotalMinor;
  final int qrisWalletAcquirerTotalMinor;
  final int qrisWalletVarianceMinor;
  final int expectedCashMinor;
  final int countedCashMinor;
  final int cashVarianceMinor;
  final StructuredReasonCode? overrideReasonCode;
  final String? approvedBySupervisorId;
  final String auditPackHash;
  final int closedAtServerMs;
  const EodReconciliationRow({
    required this.id,
    required this.shiftId,
    required this.batchNumber,
    required this.currencyCode,
    required this.cardWalTotalMinor,
    required this.cardEdcTotalMinor,
    required this.cardAcquirerTotalMinor,
    required this.cardVarianceMinor,
    required this.qrisWalletWalTotalMinor,
    required this.qrisWalletAcquirerTotalMinor,
    required this.qrisWalletVarianceMinor,
    required this.expectedCashMinor,
    required this.countedCashMinor,
    required this.cashVarianceMinor,
    this.overrideReasonCode,
    this.approvedBySupervisorId,
    required this.auditPackHash,
    required this.closedAtServerMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shift_id'] = Variable<String>(shiftId);
    map['batch_number'] = Variable<int>(batchNumber);
    map['currency_code'] = Variable<String>(currencyCode);
    map['card_wal_total_minor'] = Variable<int>(cardWalTotalMinor);
    map['card_edc_total_minor'] = Variable<int>(cardEdcTotalMinor);
    map['card_acquirer_total_minor'] = Variable<int>(cardAcquirerTotalMinor);
    map['card_variance_minor'] = Variable<int>(cardVarianceMinor);
    map['qris_wallet_wal_total_minor'] = Variable<int>(qrisWalletWalTotalMinor);
    map['qris_wallet_acquirer_total_minor'] = Variable<int>(qrisWalletAcquirerTotalMinor);
    map['qris_wallet_variance_minor'] = Variable<int>(qrisWalletVarianceMinor);
    map['expected_cash_minor'] = Variable<int>(expectedCashMinor);
    map['counted_cash_minor'] = Variable<int>(countedCashMinor);
    map['cash_variance_minor'] = Variable<int>(cashVarianceMinor);
    if (!nullToAbsent || overrideReasonCode != null) {
      map['override_reason_code'] = Variable<String>(
        $EodReconciliationsTable.$converteroverrideReasonCoden.toSql(overrideReasonCode),
      );
    }
    if (!nullToAbsent || approvedBySupervisorId != null) {
      map['approved_by_supervisor_id'] = Variable<String>(approvedBySupervisorId);
    }
    map['audit_pack_hash'] = Variable<String>(auditPackHash);
    map['closed_at_server_ms'] = Variable<int>(closedAtServerMs);
    return map;
  }

  EodReconciliationsCompanion toCompanion(bool nullToAbsent) {
    return EodReconciliationsCompanion(
      id: Value(id),
      shiftId: Value(shiftId),
      batchNumber: Value(batchNumber),
      currencyCode: Value(currencyCode),
      cardWalTotalMinor: Value(cardWalTotalMinor),
      cardEdcTotalMinor: Value(cardEdcTotalMinor),
      cardAcquirerTotalMinor: Value(cardAcquirerTotalMinor),
      cardVarianceMinor: Value(cardVarianceMinor),
      qrisWalletWalTotalMinor: Value(qrisWalletWalTotalMinor),
      qrisWalletAcquirerTotalMinor: Value(qrisWalletAcquirerTotalMinor),
      qrisWalletVarianceMinor: Value(qrisWalletVarianceMinor),
      expectedCashMinor: Value(expectedCashMinor),
      countedCashMinor: Value(countedCashMinor),
      cashVarianceMinor: Value(cashVarianceMinor),
      overrideReasonCode: overrideReasonCode == null && nullToAbsent
          ? const Value.absent()
          : Value(overrideReasonCode),
      approvedBySupervisorId: approvedBySupervisorId == null && nullToAbsent
          ? const Value.absent()
          : Value(approvedBySupervisorId),
      auditPackHash: Value(auditPackHash),
      closedAtServerMs: Value(closedAtServerMs),
    );
  }

  factory EodReconciliationRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EodReconciliationRow(
      id: serializer.fromJson<String>(json['id']),
      shiftId: serializer.fromJson<String>(json['shiftId']),
      batchNumber: serializer.fromJson<int>(json['batchNumber']),
      currencyCode: serializer.fromJson<String>(json['currencyCode']),
      cardWalTotalMinor: serializer.fromJson<int>(json['cardWalTotalMinor']),
      cardEdcTotalMinor: serializer.fromJson<int>(json['cardEdcTotalMinor']),
      cardAcquirerTotalMinor: serializer.fromJson<int>(json['cardAcquirerTotalMinor']),
      cardVarianceMinor: serializer.fromJson<int>(json['cardVarianceMinor']),
      qrisWalletWalTotalMinor: serializer.fromJson<int>(json['qrisWalletWalTotalMinor']),
      qrisWalletAcquirerTotalMinor: serializer.fromJson<int>(json['qrisWalletAcquirerTotalMinor']),
      qrisWalletVarianceMinor: serializer.fromJson<int>(json['qrisWalletVarianceMinor']),
      expectedCashMinor: serializer.fromJson<int>(json['expectedCashMinor']),
      countedCashMinor: serializer.fromJson<int>(json['countedCashMinor']),
      cashVarianceMinor: serializer.fromJson<int>(json['cashVarianceMinor']),
      overrideReasonCode: serializer.fromJson<StructuredReasonCode?>(json['overrideReasonCode']),
      approvedBySupervisorId: serializer.fromJson<String?>(json['approvedBySupervisorId']),
      auditPackHash: serializer.fromJson<String>(json['auditPackHash']),
      closedAtServerMs: serializer.fromJson<int>(json['closedAtServerMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shiftId': serializer.toJson<String>(shiftId),
      'batchNumber': serializer.toJson<int>(batchNumber),
      'currencyCode': serializer.toJson<String>(currencyCode),
      'cardWalTotalMinor': serializer.toJson<int>(cardWalTotalMinor),
      'cardEdcTotalMinor': serializer.toJson<int>(cardEdcTotalMinor),
      'cardAcquirerTotalMinor': serializer.toJson<int>(cardAcquirerTotalMinor),
      'cardVarianceMinor': serializer.toJson<int>(cardVarianceMinor),
      'qrisWalletWalTotalMinor': serializer.toJson<int>(qrisWalletWalTotalMinor),
      'qrisWalletAcquirerTotalMinor': serializer.toJson<int>(qrisWalletAcquirerTotalMinor),
      'qrisWalletVarianceMinor': serializer.toJson<int>(qrisWalletVarianceMinor),
      'expectedCashMinor': serializer.toJson<int>(expectedCashMinor),
      'countedCashMinor': serializer.toJson<int>(countedCashMinor),
      'cashVarianceMinor': serializer.toJson<int>(cashVarianceMinor),
      'overrideReasonCode': serializer.toJson<StructuredReasonCode?>(overrideReasonCode),
      'approvedBySupervisorId': serializer.toJson<String?>(approvedBySupervisorId),
      'auditPackHash': serializer.toJson<String>(auditPackHash),
      'closedAtServerMs': serializer.toJson<int>(closedAtServerMs),
    };
  }

  EodReconciliationRow copyWith({
    String? id,
    String? shiftId,
    int? batchNumber,
    String? currencyCode,
    int? cardWalTotalMinor,
    int? cardEdcTotalMinor,
    int? cardAcquirerTotalMinor,
    int? cardVarianceMinor,
    int? qrisWalletWalTotalMinor,
    int? qrisWalletAcquirerTotalMinor,
    int? qrisWalletVarianceMinor,
    int? expectedCashMinor,
    int? countedCashMinor,
    int? cashVarianceMinor,
    Value<StructuredReasonCode?> overrideReasonCode = const Value.absent(),
    Value<String?> approvedBySupervisorId = const Value.absent(),
    String? auditPackHash,
    int? closedAtServerMs,
  }) => EodReconciliationRow(
    id: id ?? this.id,
    shiftId: shiftId ?? this.shiftId,
    batchNumber: batchNumber ?? this.batchNumber,
    currencyCode: currencyCode ?? this.currencyCode,
    cardWalTotalMinor: cardWalTotalMinor ?? this.cardWalTotalMinor,
    cardEdcTotalMinor: cardEdcTotalMinor ?? this.cardEdcTotalMinor,
    cardAcquirerTotalMinor: cardAcquirerTotalMinor ?? this.cardAcquirerTotalMinor,
    cardVarianceMinor: cardVarianceMinor ?? this.cardVarianceMinor,
    qrisWalletWalTotalMinor: qrisWalletWalTotalMinor ?? this.qrisWalletWalTotalMinor,
    qrisWalletAcquirerTotalMinor: qrisWalletAcquirerTotalMinor ?? this.qrisWalletAcquirerTotalMinor,
    qrisWalletVarianceMinor: qrisWalletVarianceMinor ?? this.qrisWalletVarianceMinor,
    expectedCashMinor: expectedCashMinor ?? this.expectedCashMinor,
    countedCashMinor: countedCashMinor ?? this.countedCashMinor,
    cashVarianceMinor: cashVarianceMinor ?? this.cashVarianceMinor,
    overrideReasonCode: overrideReasonCode.present
        ? overrideReasonCode.value
        : this.overrideReasonCode,
    approvedBySupervisorId: approvedBySupervisorId.present
        ? approvedBySupervisorId.value
        : this.approvedBySupervisorId,
    auditPackHash: auditPackHash ?? this.auditPackHash,
    closedAtServerMs: closedAtServerMs ?? this.closedAtServerMs,
  );
  EodReconciliationRow copyWithCompanion(EodReconciliationsCompanion data) {
    return EodReconciliationRow(
      id: data.id.present ? data.id.value : this.id,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      batchNumber: data.batchNumber.present ? data.batchNumber.value : this.batchNumber,
      currencyCode: data.currencyCode.present ? data.currencyCode.value : this.currencyCode,
      cardWalTotalMinor: data.cardWalTotalMinor.present
          ? data.cardWalTotalMinor.value
          : this.cardWalTotalMinor,
      cardEdcTotalMinor: data.cardEdcTotalMinor.present
          ? data.cardEdcTotalMinor.value
          : this.cardEdcTotalMinor,
      cardAcquirerTotalMinor: data.cardAcquirerTotalMinor.present
          ? data.cardAcquirerTotalMinor.value
          : this.cardAcquirerTotalMinor,
      cardVarianceMinor: data.cardVarianceMinor.present
          ? data.cardVarianceMinor.value
          : this.cardVarianceMinor,
      qrisWalletWalTotalMinor: data.qrisWalletWalTotalMinor.present
          ? data.qrisWalletWalTotalMinor.value
          : this.qrisWalletWalTotalMinor,
      qrisWalletAcquirerTotalMinor: data.qrisWalletAcquirerTotalMinor.present
          ? data.qrisWalletAcquirerTotalMinor.value
          : this.qrisWalletAcquirerTotalMinor,
      qrisWalletVarianceMinor: data.qrisWalletVarianceMinor.present
          ? data.qrisWalletVarianceMinor.value
          : this.qrisWalletVarianceMinor,
      expectedCashMinor: data.expectedCashMinor.present
          ? data.expectedCashMinor.value
          : this.expectedCashMinor,
      countedCashMinor: data.countedCashMinor.present
          ? data.countedCashMinor.value
          : this.countedCashMinor,
      cashVarianceMinor: data.cashVarianceMinor.present
          ? data.cashVarianceMinor.value
          : this.cashVarianceMinor,
      overrideReasonCode: data.overrideReasonCode.present
          ? data.overrideReasonCode.value
          : this.overrideReasonCode,
      approvedBySupervisorId: data.approvedBySupervisorId.present
          ? data.approvedBySupervisorId.value
          : this.approvedBySupervisorId,
      auditPackHash: data.auditPackHash.present ? data.auditPackHash.value : this.auditPackHash,
      closedAtServerMs: data.closedAtServerMs.present
          ? data.closedAtServerMs.value
          : this.closedAtServerMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EodReconciliationRow(')
          ..write('id: $id, ')
          ..write('shiftId: $shiftId, ')
          ..write('batchNumber: $batchNumber, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('cardWalTotalMinor: $cardWalTotalMinor, ')
          ..write('cardEdcTotalMinor: $cardEdcTotalMinor, ')
          ..write('cardAcquirerTotalMinor: $cardAcquirerTotalMinor, ')
          ..write('cardVarianceMinor: $cardVarianceMinor, ')
          ..write('qrisWalletWalTotalMinor: $qrisWalletWalTotalMinor, ')
          ..write('qrisWalletAcquirerTotalMinor: $qrisWalletAcquirerTotalMinor, ')
          ..write('qrisWalletVarianceMinor: $qrisWalletVarianceMinor, ')
          ..write('expectedCashMinor: $expectedCashMinor, ')
          ..write('countedCashMinor: $countedCashMinor, ')
          ..write('cashVarianceMinor: $cashVarianceMinor, ')
          ..write('overrideReasonCode: $overrideReasonCode, ')
          ..write('approvedBySupervisorId: $approvedBySupervisorId, ')
          ..write('auditPackHash: $auditPackHash, ')
          ..write('closedAtServerMs: $closedAtServerMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shiftId,
    batchNumber,
    currencyCode,
    cardWalTotalMinor,
    cardEdcTotalMinor,
    cardAcquirerTotalMinor,
    cardVarianceMinor,
    qrisWalletWalTotalMinor,
    qrisWalletAcquirerTotalMinor,
    qrisWalletVarianceMinor,
    expectedCashMinor,
    countedCashMinor,
    cashVarianceMinor,
    overrideReasonCode,
    approvedBySupervisorId,
    auditPackHash,
    closedAtServerMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EodReconciliationRow &&
          other.id == this.id &&
          other.shiftId == this.shiftId &&
          other.batchNumber == this.batchNumber &&
          other.currencyCode == this.currencyCode &&
          other.cardWalTotalMinor == this.cardWalTotalMinor &&
          other.cardEdcTotalMinor == this.cardEdcTotalMinor &&
          other.cardAcquirerTotalMinor == this.cardAcquirerTotalMinor &&
          other.cardVarianceMinor == this.cardVarianceMinor &&
          other.qrisWalletWalTotalMinor == this.qrisWalletWalTotalMinor &&
          other.qrisWalletAcquirerTotalMinor == this.qrisWalletAcquirerTotalMinor &&
          other.qrisWalletVarianceMinor == this.qrisWalletVarianceMinor &&
          other.expectedCashMinor == this.expectedCashMinor &&
          other.countedCashMinor == this.countedCashMinor &&
          other.cashVarianceMinor == this.cashVarianceMinor &&
          other.overrideReasonCode == this.overrideReasonCode &&
          other.approvedBySupervisorId == this.approvedBySupervisorId &&
          other.auditPackHash == this.auditPackHash &&
          other.closedAtServerMs == this.closedAtServerMs);
}

class EodReconciliationsCompanion extends UpdateCompanion<EodReconciliationRow> {
  final Value<String> id;
  final Value<String> shiftId;
  final Value<int> batchNumber;
  final Value<String> currencyCode;
  final Value<int> cardWalTotalMinor;
  final Value<int> cardEdcTotalMinor;
  final Value<int> cardAcquirerTotalMinor;
  final Value<int> cardVarianceMinor;
  final Value<int> qrisWalletWalTotalMinor;
  final Value<int> qrisWalletAcquirerTotalMinor;
  final Value<int> qrisWalletVarianceMinor;
  final Value<int> expectedCashMinor;
  final Value<int> countedCashMinor;
  final Value<int> cashVarianceMinor;
  final Value<StructuredReasonCode?> overrideReasonCode;
  final Value<String?> approvedBySupervisorId;
  final Value<String> auditPackHash;
  final Value<int> closedAtServerMs;
  final Value<int> rowid;
  const EodReconciliationsCompanion({
    this.id = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.batchNumber = const Value.absent(),
    this.currencyCode = const Value.absent(),
    this.cardWalTotalMinor = const Value.absent(),
    this.cardEdcTotalMinor = const Value.absent(),
    this.cardAcquirerTotalMinor = const Value.absent(),
    this.cardVarianceMinor = const Value.absent(),
    this.qrisWalletWalTotalMinor = const Value.absent(),
    this.qrisWalletAcquirerTotalMinor = const Value.absent(),
    this.qrisWalletVarianceMinor = const Value.absent(),
    this.expectedCashMinor = const Value.absent(),
    this.countedCashMinor = const Value.absent(),
    this.cashVarianceMinor = const Value.absent(),
    this.overrideReasonCode = const Value.absent(),
    this.approvedBySupervisorId = const Value.absent(),
    this.auditPackHash = const Value.absent(),
    this.closedAtServerMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EodReconciliationsCompanion.insert({
    required String id,
    required String shiftId,
    required int batchNumber,
    required String currencyCode,
    required int cardWalTotalMinor,
    required int cardEdcTotalMinor,
    required int cardAcquirerTotalMinor,
    required int cardVarianceMinor,
    required int qrisWalletWalTotalMinor,
    required int qrisWalletAcquirerTotalMinor,
    required int qrisWalletVarianceMinor,
    required int expectedCashMinor,
    required int countedCashMinor,
    required int cashVarianceMinor,
    this.overrideReasonCode = const Value.absent(),
    this.approvedBySupervisorId = const Value.absent(),
    required String auditPackHash,
    required int closedAtServerMs,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shiftId = Value(shiftId),
       batchNumber = Value(batchNumber),
       currencyCode = Value(currencyCode),
       cardWalTotalMinor = Value(cardWalTotalMinor),
       cardEdcTotalMinor = Value(cardEdcTotalMinor),
       cardAcquirerTotalMinor = Value(cardAcquirerTotalMinor),
       cardVarianceMinor = Value(cardVarianceMinor),
       qrisWalletWalTotalMinor = Value(qrisWalletWalTotalMinor),
       qrisWalletAcquirerTotalMinor = Value(qrisWalletAcquirerTotalMinor),
       qrisWalletVarianceMinor = Value(qrisWalletVarianceMinor),
       expectedCashMinor = Value(expectedCashMinor),
       countedCashMinor = Value(countedCashMinor),
       cashVarianceMinor = Value(cashVarianceMinor),
       auditPackHash = Value(auditPackHash),
       closedAtServerMs = Value(closedAtServerMs);
  static Insertable<EodReconciliationRow> custom({
    Expression<String>? id,
    Expression<String>? shiftId,
    Expression<int>? batchNumber,
    Expression<String>? currencyCode,
    Expression<int>? cardWalTotalMinor,
    Expression<int>? cardEdcTotalMinor,
    Expression<int>? cardAcquirerTotalMinor,
    Expression<int>? cardVarianceMinor,
    Expression<int>? qrisWalletWalTotalMinor,
    Expression<int>? qrisWalletAcquirerTotalMinor,
    Expression<int>? qrisWalletVarianceMinor,
    Expression<int>? expectedCashMinor,
    Expression<int>? countedCashMinor,
    Expression<int>? cashVarianceMinor,
    Expression<String>? overrideReasonCode,
    Expression<String>? approvedBySupervisorId,
    Expression<String>? auditPackHash,
    Expression<int>? closedAtServerMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shiftId != null) 'shift_id': shiftId,
      if (batchNumber != null) 'batch_number': batchNumber,
      if (currencyCode != null) 'currency_code': currencyCode,
      if (cardWalTotalMinor != null) 'card_wal_total_minor': cardWalTotalMinor,
      if (cardEdcTotalMinor != null) 'card_edc_total_minor': cardEdcTotalMinor,
      if (cardAcquirerTotalMinor != null) 'card_acquirer_total_minor': cardAcquirerTotalMinor,
      if (cardVarianceMinor != null) 'card_variance_minor': cardVarianceMinor,
      if (qrisWalletWalTotalMinor != null) 'qris_wallet_wal_total_minor': qrisWalletWalTotalMinor,
      if (qrisWalletAcquirerTotalMinor != null)
        'qris_wallet_acquirer_total_minor': qrisWalletAcquirerTotalMinor,
      if (qrisWalletVarianceMinor != null) 'qris_wallet_variance_minor': qrisWalletVarianceMinor,
      if (expectedCashMinor != null) 'expected_cash_minor': expectedCashMinor,
      if (countedCashMinor != null) 'counted_cash_minor': countedCashMinor,
      if (cashVarianceMinor != null) 'cash_variance_minor': cashVarianceMinor,
      if (overrideReasonCode != null) 'override_reason_code': overrideReasonCode,
      if (approvedBySupervisorId != null) 'approved_by_supervisor_id': approvedBySupervisorId,
      if (auditPackHash != null) 'audit_pack_hash': auditPackHash,
      if (closedAtServerMs != null) 'closed_at_server_ms': closedAtServerMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EodReconciliationsCompanion copyWith({
    Value<String>? id,
    Value<String>? shiftId,
    Value<int>? batchNumber,
    Value<String>? currencyCode,
    Value<int>? cardWalTotalMinor,
    Value<int>? cardEdcTotalMinor,
    Value<int>? cardAcquirerTotalMinor,
    Value<int>? cardVarianceMinor,
    Value<int>? qrisWalletWalTotalMinor,
    Value<int>? qrisWalletAcquirerTotalMinor,
    Value<int>? qrisWalletVarianceMinor,
    Value<int>? expectedCashMinor,
    Value<int>? countedCashMinor,
    Value<int>? cashVarianceMinor,
    Value<StructuredReasonCode?>? overrideReasonCode,
    Value<String?>? approvedBySupervisorId,
    Value<String>? auditPackHash,
    Value<int>? closedAtServerMs,
    Value<int>? rowid,
  }) {
    return EodReconciliationsCompanion(
      id: id ?? this.id,
      shiftId: shiftId ?? this.shiftId,
      batchNumber: batchNumber ?? this.batchNumber,
      currencyCode: currencyCode ?? this.currencyCode,
      cardWalTotalMinor: cardWalTotalMinor ?? this.cardWalTotalMinor,
      cardEdcTotalMinor: cardEdcTotalMinor ?? this.cardEdcTotalMinor,
      cardAcquirerTotalMinor: cardAcquirerTotalMinor ?? this.cardAcquirerTotalMinor,
      cardVarianceMinor: cardVarianceMinor ?? this.cardVarianceMinor,
      qrisWalletWalTotalMinor: qrisWalletWalTotalMinor ?? this.qrisWalletWalTotalMinor,
      qrisWalletAcquirerTotalMinor:
          qrisWalletAcquirerTotalMinor ?? this.qrisWalletAcquirerTotalMinor,
      qrisWalletVarianceMinor: qrisWalletVarianceMinor ?? this.qrisWalletVarianceMinor,
      expectedCashMinor: expectedCashMinor ?? this.expectedCashMinor,
      countedCashMinor: countedCashMinor ?? this.countedCashMinor,
      cashVarianceMinor: cashVarianceMinor ?? this.cashVarianceMinor,
      overrideReasonCode: overrideReasonCode ?? this.overrideReasonCode,
      approvedBySupervisorId: approvedBySupervisorId ?? this.approvedBySupervisorId,
      auditPackHash: auditPackHash ?? this.auditPackHash,
      closedAtServerMs: closedAtServerMs ?? this.closedAtServerMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<String>(shiftId.value);
    }
    if (batchNumber.present) {
      map['batch_number'] = Variable<int>(batchNumber.value);
    }
    if (currencyCode.present) {
      map['currency_code'] = Variable<String>(currencyCode.value);
    }
    if (cardWalTotalMinor.present) {
      map['card_wal_total_minor'] = Variable<int>(cardWalTotalMinor.value);
    }
    if (cardEdcTotalMinor.present) {
      map['card_edc_total_minor'] = Variable<int>(cardEdcTotalMinor.value);
    }
    if (cardAcquirerTotalMinor.present) {
      map['card_acquirer_total_minor'] = Variable<int>(cardAcquirerTotalMinor.value);
    }
    if (cardVarianceMinor.present) {
      map['card_variance_minor'] = Variable<int>(cardVarianceMinor.value);
    }
    if (qrisWalletWalTotalMinor.present) {
      map['qris_wallet_wal_total_minor'] = Variable<int>(qrisWalletWalTotalMinor.value);
    }
    if (qrisWalletAcquirerTotalMinor.present) {
      map['qris_wallet_acquirer_total_minor'] = Variable<int>(qrisWalletAcquirerTotalMinor.value);
    }
    if (qrisWalletVarianceMinor.present) {
      map['qris_wallet_variance_minor'] = Variable<int>(qrisWalletVarianceMinor.value);
    }
    if (expectedCashMinor.present) {
      map['expected_cash_minor'] = Variable<int>(expectedCashMinor.value);
    }
    if (countedCashMinor.present) {
      map['counted_cash_minor'] = Variable<int>(countedCashMinor.value);
    }
    if (cashVarianceMinor.present) {
      map['cash_variance_minor'] = Variable<int>(cashVarianceMinor.value);
    }
    if (overrideReasonCode.present) {
      map['override_reason_code'] = Variable<String>(
        $EodReconciliationsTable.$converteroverrideReasonCoden.toSql(overrideReasonCode.value),
      );
    }
    if (approvedBySupervisorId.present) {
      map['approved_by_supervisor_id'] = Variable<String>(approvedBySupervisorId.value);
    }
    if (auditPackHash.present) {
      map['audit_pack_hash'] = Variable<String>(auditPackHash.value);
    }
    if (closedAtServerMs.present) {
      map['closed_at_server_ms'] = Variable<int>(closedAtServerMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EodReconciliationsCompanion(')
          ..write('id: $id, ')
          ..write('shiftId: $shiftId, ')
          ..write('batchNumber: $batchNumber, ')
          ..write('currencyCode: $currencyCode, ')
          ..write('cardWalTotalMinor: $cardWalTotalMinor, ')
          ..write('cardEdcTotalMinor: $cardEdcTotalMinor, ')
          ..write('cardAcquirerTotalMinor: $cardAcquirerTotalMinor, ')
          ..write('cardVarianceMinor: $cardVarianceMinor, ')
          ..write('qrisWalletWalTotalMinor: $qrisWalletWalTotalMinor, ')
          ..write('qrisWalletAcquirerTotalMinor: $qrisWalletAcquirerTotalMinor, ')
          ..write('qrisWalletVarianceMinor: $qrisWalletVarianceMinor, ')
          ..write('expectedCashMinor: $expectedCashMinor, ')
          ..write('countedCashMinor: $countedCashMinor, ')
          ..write('cashVarianceMinor: $cashVarianceMinor, ')
          ..write('overrideReasonCode: $overrideReasonCode, ')
          ..write('approvedBySupervisorId: $approvedBySupervisorId, ')
          ..write('auditPackHash: $auditPackHash, ')
          ..write('closedAtServerMs: $closedAtServerMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$PosDatabase extends GeneratedDatabase {
  _$PosDatabase(QueryExecutor e) : super(e);
  $PosDatabaseManager get managers => $PosDatabaseManager(this);
  late final $CurrenciesTable currencies = $CurrenciesTable(this);
  late final $TerminalConfigsTable terminalConfigs = $TerminalConfigsTable(this);
  late final $OperatorsTable operators = $OperatorsTable(this);
  late final $CatalogCategoriesTable catalogCategories = $CatalogCategoriesTable(this);
  late final $CatalogItemsTable catalogItems = $CatalogItemsTable(this);
  late final $ShiftSessionsTable shiftSessions = $ShiftSessionsTable(this);
  late final $OrdersTable orders = $OrdersTable(this);
  late final $OrderLineItemsTable orderLineItems = $OrderLineItemsTable(this);
  late final $PaymentLegsTable paymentLegs = $PaymentLegsTable(this);
  late final $LedgerEntriesTable ledgerEntries = $LedgerEntriesTable(this);
  late final $RefundRecordsTable refundRecords = $RefundRecordsTable(this);
  late final $OfflineQueueItemsTable offlineQueueItems = $OfflineQueueItemsTable(this);
  late final $ExceptionEventsTable exceptionEvents = $ExceptionEventsTable(this);
  late final $EodReconciliationsTable eodReconciliations = $EodReconciliationsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    currencies,
    terminalConfigs,
    operators,
    catalogCategories,
    catalogItems,
    shiftSessions,
    orders,
    orderLineItems,
    paymentLegs,
    ledgerEntries,
    refundRecords,
    offlineQueueItems,
    exceptionEvents,
    eodReconciliations,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('catalog_items', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('order_line_items', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('payment_legs', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('offline_queue_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('orders', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('exception_events', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('payment_legs', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('exception_events', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$CurrenciesTableCreateCompanionBuilder =
    CurrenciesCompanion Function({
      required String code,
      required String symbol,
      required int decimalDigits,
      required String groupSeparator,
      required String decimalSeparator,
      Value<int> rowid,
    });
typedef $$CurrenciesTableUpdateCompanionBuilder =
    CurrenciesCompanion Function({
      Value<String> code,
      Value<String> symbol,
      Value<int> decimalDigits,
      Value<String> groupSeparator,
      Value<String> decimalSeparator,
      Value<int> rowid,
    });

final class $$CurrenciesTableReferences
    extends BaseReferences<_$PosDatabase, $CurrenciesTable, CurrencyRow> {
  $$CurrenciesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TerminalConfigsTable, List<TerminalConfigRow>>
  _terminalConfigsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.terminalConfigs,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.terminalConfigs.currencyCode),
  );

  $$TerminalConfigsTableProcessedTableManager get terminalConfigsRefs {
    final manager = $$TerminalConfigsTableTableManager(
      $_db,
      $_db.terminalConfigs,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_terminalConfigsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$CatalogItemsTable, List<CatalogItemRow>> _catalogItemsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.catalogItems,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.catalogItems.currencyCode),
  );

  $$CatalogItemsTableProcessedTableManager get catalogItemsRefs {
    final manager = $$CatalogItemsTableTableManager(
      $_db,
      $_db.catalogItems,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_catalogItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ShiftSessionsTable, List<ShiftSessionRow>> _shiftSessionsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shiftSessions,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.shiftSessions.currencyCode),
  );

  $$ShiftSessionsTableProcessedTableManager get shiftSessionsRefs {
    final manager = $$ShiftSessionsTableTableManager(
      $_db,
      $_db.shiftSessions,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_shiftSessionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$OrdersTable, List<OrderRow>> _ordersRefsTable(_$PosDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.orders,
        aliasName: $_aliasNameGenerator(db.currencies.code, db.orders.currencyCode),
      );

  $$OrdersTableProcessedTableManager get ordersRefs {
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_ordersRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$OrderLineItemsTable, List<OrderLineItemRow>> _orderLineItemsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.orderLineItems,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.orderLineItems.currencyCode),
  );

  $$OrderLineItemsTableProcessedTableManager get orderLineItemsRefs {
    final manager = $$OrderLineItemsTableTableManager(
      $_db,
      $_db.orderLineItems,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_orderLineItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PaymentLegsTable, List<PaymentLegRow>> _paymentLegsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.paymentLegs,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.paymentLegs.currencyCode),
  );

  $$PaymentLegsTableProcessedTableManager get paymentLegsRefs {
    final manager = $$PaymentLegsTableTableManager(
      $_db,
      $_db.paymentLegs,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_paymentLegsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LedgerEntriesTable, List<LedgerEntryRow>> _ledgerEntriesRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.ledgerEntries,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.ledgerEntries.currencyCode),
  );

  $$LedgerEntriesTableProcessedTableManager get ledgerEntriesRefs {
    final manager = $$LedgerEntriesTableTableManager(
      $_db,
      $_db.ledgerEntries,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_ledgerEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$RefundRecordsTable, List<RefundRecordRow>> _refundRecordsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.refundRecords,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.refundRecords.currencyCode),
  );

  $$RefundRecordsTableProcessedTableManager get refundRecordsRefs {
    final manager = $$RefundRecordsTableTableManager(
      $_db,
      $_db.refundRecords,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_refundRecordsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ExceptionEventsTable, List<ExceptionEventRow>>
  _exceptionEventsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.exceptionEvents,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.exceptionEvents.currencyCode),
  );

  $$ExceptionEventsTableProcessedTableManager get exceptionEventsRefs {
    final manager = $$ExceptionEventsTableTableManager(
      $_db,
      $_db.exceptionEvents,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_exceptionEventsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$EodReconciliationsTable, List<EodReconciliationRow>>
  _eodReconciliationsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.eodReconciliations,
    aliasName: $_aliasNameGenerator(db.currencies.code, db.eodReconciliations.currencyCode),
  );

  $$EodReconciliationsTableProcessedTableManager get eodReconciliationsRefs {
    final manager = $$EodReconciliationsTableTableManager(
      $_db,
      $_db.eodReconciliations,
    ).filter((f) => f.currencyCode.code.sqlEquals($_itemColumn<String>('code')!));

    final cache = $_typedResult.readTableOrNull(_eodReconciliationsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CurrenciesTableFilterComposer extends Composer<_$PosDatabase, $CurrenciesTable> {
  $$CurrenciesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get decimalDigits =>
      $composableBuilder(column: $table.decimalDigits, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get groupSeparator =>
      $composableBuilder(column: $table.groupSeparator, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get decimalSeparator => $composableBuilder(
    column: $table.decimalSeparator,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> terminalConfigsRefs(
    Expression<bool> Function($$TerminalConfigsTableFilterComposer f) f,
  ) {
    final $$TerminalConfigsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.terminalConfigs,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TerminalConfigsTableFilterComposer(
            $db: $db,
            $table: $db.terminalConfigs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> catalogItemsRefs(
    Expression<bool> Function($$CatalogItemsTableFilterComposer f) f,
  ) {
    final $$CatalogItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.catalogItems,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CatalogItemsTableFilterComposer(
            $db: $db,
            $table: $db.catalogItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> shiftSessionsRefs(
    Expression<bool> Function($$ShiftSessionsTableFilterComposer f) f,
  ) {
    final $$ShiftSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableFilterComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ordersRefs(Expression<bool> Function($$OrdersTableFilterComposer f) f) {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> orderLineItemsRefs(
    Expression<bool> Function($$OrderLineItemsTableFilterComposer f) f,
  ) {
    final $$OrderLineItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.orderLineItems,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrderLineItemsTableFilterComposer(
            $db: $db,
            $table: $db.orderLineItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentLegsRefs(
    Expression<bool> Function($$PaymentLegsTableFilterComposer f) f,
  ) {
    final $$PaymentLegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableFilterComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ledgerEntriesRefs(
    Expression<bool> Function($$LedgerEntriesTableFilterComposer f) f,
  ) {
    final $$LedgerEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerEntriesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> refundRecordsRefs(
    Expression<bool> Function($$RefundRecordsTableFilterComposer f) f,
  ) {
    final $$RefundRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableFilterComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> exceptionEventsRefs(
    Expression<bool> Function($$ExceptionEventsTableFilterComposer f) f,
  ) {
    final $$ExceptionEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.exceptionEvents,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExceptionEventsTableFilterComposer(
            $db: $db,
            $table: $db.exceptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> eodReconciliationsRefs(
    Expression<bool> Function($$EodReconciliationsTableFilterComposer f) f,
  ) {
    final $$EodReconciliationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.eodReconciliations,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$EodReconciliationsTableFilterComposer(
            $db: $db,
            $table: $db.eodReconciliations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CurrenciesTableOrderingComposer extends Composer<_$PosDatabase, $CurrenciesTable> {
  $$CurrenciesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get decimalDigits => $composableBuilder(
    column: $table.decimalDigits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupSeparator => $composableBuilder(
    column: $table.groupSeparator,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get decimalSeparator => $composableBuilder(
    column: $table.decimalSeparator,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CurrenciesTableAnnotationComposer extends Composer<_$PosDatabase, $CurrenciesTable> {
  $$CurrenciesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => column);

  GeneratedColumn<int> get decimalDigits =>
      $composableBuilder(column: $table.decimalDigits, builder: (column) => column);

  GeneratedColumn<String> get groupSeparator =>
      $composableBuilder(column: $table.groupSeparator, builder: (column) => column);

  GeneratedColumn<String> get decimalSeparator =>
      $composableBuilder(column: $table.decimalSeparator, builder: (column) => column);

  Expression<T> terminalConfigsRefs<T extends Object>(
    Expression<T> Function($$TerminalConfigsTableAnnotationComposer a) f,
  ) {
    final $$TerminalConfigsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.terminalConfigs,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TerminalConfigsTableAnnotationComposer(
            $db: $db,
            $table: $db.terminalConfigs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> catalogItemsRefs<T extends Object>(
    Expression<T> Function($$CatalogItemsTableAnnotationComposer a) f,
  ) {
    final $$CatalogItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.catalogItems,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CatalogItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> shiftSessionsRefs<T extends Object>(
    Expression<T> Function($$ShiftSessionsTableAnnotationComposer a) f,
  ) {
    final $$ShiftSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ordersRefs<T extends Object>(
    Expression<T> Function($$OrdersTableAnnotationComposer a) f,
  ) {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> orderLineItemsRefs<T extends Object>(
    Expression<T> Function($$OrderLineItemsTableAnnotationComposer a) f,
  ) {
    final $$OrderLineItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.orderLineItems,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrderLineItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.orderLineItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentLegsRefs<T extends Object>(
    Expression<T> Function($$PaymentLegsTableAnnotationComposer a) f,
  ) {
    final $$PaymentLegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ledgerEntriesRefs<T extends Object>(
    Expression<T> Function($$LedgerEntriesTableAnnotationComposer a) f,
  ) {
    final $$LedgerEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> refundRecordsRefs<T extends Object>(
    Expression<T> Function($$RefundRecordsTableAnnotationComposer a) f,
  ) {
    final $$RefundRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> exceptionEventsRefs<T extends Object>(
    Expression<T> Function($$ExceptionEventsTableAnnotationComposer a) f,
  ) {
    final $$ExceptionEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.exceptionEvents,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExceptionEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.exceptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> eodReconciliationsRefs<T extends Object>(
    Expression<T> Function($$EodReconciliationsTableAnnotationComposer a) f,
  ) {
    final $$EodReconciliationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.code,
      referencedTable: $db.eodReconciliations,
      getReferencedColumn: (t) => t.currencyCode,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$EodReconciliationsTableAnnotationComposer(
            $db: $db,
            $table: $db.eodReconciliations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CurrenciesTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $CurrenciesTable,
          CurrencyRow,
          $$CurrenciesTableFilterComposer,
          $$CurrenciesTableOrderingComposer,
          $$CurrenciesTableAnnotationComposer,
          $$CurrenciesTableCreateCompanionBuilder,
          $$CurrenciesTableUpdateCompanionBuilder,
          (CurrencyRow, $$CurrenciesTableReferences),
          CurrencyRow,
          PrefetchHooks Function({
            bool terminalConfigsRefs,
            bool catalogItemsRefs,
            bool shiftSessionsRefs,
            bool ordersRefs,
            bool orderLineItemsRefs,
            bool paymentLegsRefs,
            bool ledgerEntriesRefs,
            bool refundRecordsRefs,
            bool exceptionEventsRefs,
            bool eodReconciliationsRefs,
          })
        > {
  $$CurrenciesTableTableManager(_$PosDatabase db, $CurrenciesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CurrenciesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CurrenciesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CurrenciesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> code = const Value.absent(),
                Value<String> symbol = const Value.absent(),
                Value<int> decimalDigits = const Value.absent(),
                Value<String> groupSeparator = const Value.absent(),
                Value<String> decimalSeparator = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CurrenciesCompanion(
                code: code,
                symbol: symbol,
                decimalDigits: decimalDigits,
                groupSeparator: groupSeparator,
                decimalSeparator: decimalSeparator,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String code,
                required String symbol,
                required int decimalDigits,
                required String groupSeparator,
                required String decimalSeparator,
                Value<int> rowid = const Value.absent(),
              }) => CurrenciesCompanion.insert(
                code: code,
                symbol: symbol,
                decimalDigits: decimalDigits,
                groupSeparator: groupSeparator,
                decimalSeparator: decimalSeparator,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$CurrenciesTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                terminalConfigsRefs = false,
                catalogItemsRefs = false,
                shiftSessionsRefs = false,
                ordersRefs = false,
                orderLineItemsRefs = false,
                paymentLegsRefs = false,
                ledgerEntriesRefs = false,
                refundRecordsRefs = false,
                exceptionEventsRefs = false,
                eodReconciliationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (terminalConfigsRefs) db.terminalConfigs,
                    if (catalogItemsRefs) db.catalogItems,
                    if (shiftSessionsRefs) db.shiftSessions,
                    if (ordersRefs) db.orders,
                    if (orderLineItemsRefs) db.orderLineItems,
                    if (paymentLegsRefs) db.paymentLegs,
                    if (ledgerEntriesRefs) db.ledgerEntries,
                    if (refundRecordsRefs) db.refundRecords,
                    if (exceptionEventsRefs) db.exceptionEvents,
                    if (eodReconciliationsRefs) db.eodReconciliations,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (terminalConfigsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, TerminalConfigRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._terminalConfigsRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).terminalConfigsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (catalogItemsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, CatalogItemRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._catalogItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).catalogItemsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (shiftSessionsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, ShiftSessionRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._shiftSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).shiftSessionsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (ordersRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, OrderRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._ordersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).ordersRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (orderLineItemsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, OrderLineItemRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._orderLineItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).orderLineItemsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (paymentLegsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, PaymentLegRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._paymentLegsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).paymentLegsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (ledgerEntriesRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, LedgerEntryRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._ledgerEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).ledgerEntriesRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (refundRecordsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, RefundRecordRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._refundRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).refundRecordsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (exceptionEventsRefs)
                        await $_getPrefetchedData<CurrencyRow, $CurrenciesTable, ExceptionEventRow>(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._exceptionEventsRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).exceptionEventsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                      if (eodReconciliationsRefs)
                        await $_getPrefetchedData<
                          CurrencyRow,
                          $CurrenciesTable,
                          EodReconciliationRow
                        >(
                          currentTable: table,
                          referencedTable: $$CurrenciesTableReferences._eodReconciliationsRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $$CurrenciesTableReferences(db, table, p0).eodReconciliationsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.currencyCode == item.code),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CurrenciesTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $CurrenciesTable,
      CurrencyRow,
      $$CurrenciesTableFilterComposer,
      $$CurrenciesTableOrderingComposer,
      $$CurrenciesTableAnnotationComposer,
      $$CurrenciesTableCreateCompanionBuilder,
      $$CurrenciesTableUpdateCompanionBuilder,
      (CurrencyRow, $$CurrenciesTableReferences),
      CurrencyRow,
      PrefetchHooks Function({
        bool terminalConfigsRefs,
        bool catalogItemsRefs,
        bool shiftSessionsRefs,
        bool ordersRefs,
        bool orderLineItemsRefs,
        bool paymentLegsRefs,
        bool ledgerEntriesRefs,
        bool refundRecordsRefs,
        bool exceptionEventsRefs,
        bool eodReconciliationsRefs,
      })
    >;
typedef $$TerminalConfigsTableCreateCompanionBuilder =
    TerminalConfigsCompanion Function({
      required String terminalId,
      required String storeName,
      required String branchCode,
      required String registerLabel,
      required String currencyCode,
      required String moneySettingsJson,
      Value<String?> bookingHoursJson,
      required int defaultFloatMinor,
      Value<bool> inventoryTrackingEnabled,
      Value<int> rowid,
    });
typedef $$TerminalConfigsTableUpdateCompanionBuilder =
    TerminalConfigsCompanion Function({
      Value<String> terminalId,
      Value<String> storeName,
      Value<String> branchCode,
      Value<String> registerLabel,
      Value<String> currencyCode,
      Value<String> moneySettingsJson,
      Value<String?> bookingHoursJson,
      Value<int> defaultFloatMinor,
      Value<bool> inventoryTrackingEnabled,
      Value<int> rowid,
    });

final class $$TerminalConfigsTableReferences
    extends BaseReferences<_$PosDatabase, $TerminalConfigsTable, TerminalConfigRow> {
  $$TerminalConfigsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.terminalConfigs.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$ShiftSessionsTable, List<ShiftSessionRow>> _shiftSessionsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shiftSessions,
    aliasName: $_aliasNameGenerator(db.terminalConfigs.terminalId, db.shiftSessions.terminalId),
  );

  $$ShiftSessionsTableProcessedTableManager get shiftSessionsRefs {
    final manager = $$ShiftSessionsTableTableManager(
      $_db,
      $_db.shiftSessions,
    ).filter((f) => f.terminalId.terminalId.sqlEquals($_itemColumn<String>('terminal_id')!));

    final cache = $_typedResult.readTableOrNull(_shiftSessionsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$TerminalConfigsTableFilterComposer extends Composer<_$PosDatabase, $TerminalConfigsTable> {
  $$TerminalConfigsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get terminalId =>
      $composableBuilder(column: $table.terminalId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get storeName =>
      $composableBuilder(column: $table.storeName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get branchCode =>
      $composableBuilder(column: $table.branchCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get registerLabel =>
      $composableBuilder(column: $table.registerLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get moneySettingsJson => $composableBuilder(
    column: $table.moneySettingsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookingHoursJson => $composableBuilder(
    column: $table.bookingHoursJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultFloatMinor => $composableBuilder(
    column: $table.defaultFloatMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get inventoryTrackingEnabled => $composableBuilder(
    column: $table.inventoryTrackingEnabled,
    builder: (column) => ColumnFilters(column),
  );

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> shiftSessionsRefs(
    Expression<bool> Function($$ShiftSessionsTableFilterComposer f) f,
  ) {
    final $$ShiftSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.terminalId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.terminalId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableFilterComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TerminalConfigsTableOrderingComposer
    extends Composer<_$PosDatabase, $TerminalConfigsTable> {
  $$TerminalConfigsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get terminalId =>
      $composableBuilder(column: $table.terminalId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get storeName =>
      $composableBuilder(column: $table.storeName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get branchCode =>
      $composableBuilder(column: $table.branchCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get registerLabel => $composableBuilder(
    column: $table.registerLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get moneySettingsJson => $composableBuilder(
    column: $table.moneySettingsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookingHoursJson => $composableBuilder(
    column: $table.bookingHoursJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultFloatMinor => $composableBuilder(
    column: $table.defaultFloatMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get inventoryTrackingEnabled => $composableBuilder(
    column: $table.inventoryTrackingEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TerminalConfigsTableAnnotationComposer
    extends Composer<_$PosDatabase, $TerminalConfigsTable> {
  $$TerminalConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get terminalId =>
      $composableBuilder(column: $table.terminalId, builder: (column) => column);

  GeneratedColumn<String> get storeName =>
      $composableBuilder(column: $table.storeName, builder: (column) => column);

  GeneratedColumn<String> get branchCode =>
      $composableBuilder(column: $table.branchCode, builder: (column) => column);

  GeneratedColumn<String> get registerLabel =>
      $composableBuilder(column: $table.registerLabel, builder: (column) => column);

  GeneratedColumn<String> get moneySettingsJson =>
      $composableBuilder(column: $table.moneySettingsJson, builder: (column) => column);

  GeneratedColumn<String> get bookingHoursJson =>
      $composableBuilder(column: $table.bookingHoursJson, builder: (column) => column);

  GeneratedColumn<int> get defaultFloatMinor =>
      $composableBuilder(column: $table.defaultFloatMinor, builder: (column) => column);

  GeneratedColumn<bool> get inventoryTrackingEnabled =>
      $composableBuilder(column: $table.inventoryTrackingEnabled, builder: (column) => column);

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> shiftSessionsRefs<T extends Object>(
    Expression<T> Function($$ShiftSessionsTableAnnotationComposer a) f,
  ) {
    final $$ShiftSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.terminalId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.terminalId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TerminalConfigsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $TerminalConfigsTable,
          TerminalConfigRow,
          $$TerminalConfigsTableFilterComposer,
          $$TerminalConfigsTableOrderingComposer,
          $$TerminalConfigsTableAnnotationComposer,
          $$TerminalConfigsTableCreateCompanionBuilder,
          $$TerminalConfigsTableUpdateCompanionBuilder,
          (TerminalConfigRow, $$TerminalConfigsTableReferences),
          TerminalConfigRow,
          PrefetchHooks Function({bool currencyCode, bool shiftSessionsRefs})
        > {
  $$TerminalConfigsTableTableManager(_$PosDatabase db, $TerminalConfigsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TerminalConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TerminalConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TerminalConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> terminalId = const Value.absent(),
                Value<String> storeName = const Value.absent(),
                Value<String> branchCode = const Value.absent(),
                Value<String> registerLabel = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> moneySettingsJson = const Value.absent(),
                Value<String?> bookingHoursJson = const Value.absent(),
                Value<int> defaultFloatMinor = const Value.absent(),
                Value<bool> inventoryTrackingEnabled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TerminalConfigsCompanion(
                terminalId: terminalId,
                storeName: storeName,
                branchCode: branchCode,
                registerLabel: registerLabel,
                currencyCode: currencyCode,
                moneySettingsJson: moneySettingsJson,
                bookingHoursJson: bookingHoursJson,
                defaultFloatMinor: defaultFloatMinor,
                inventoryTrackingEnabled: inventoryTrackingEnabled,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String terminalId,
                required String storeName,
                required String branchCode,
                required String registerLabel,
                required String currencyCode,
                required String moneySettingsJson,
                Value<String?> bookingHoursJson = const Value.absent(),
                required int defaultFloatMinor,
                Value<bool> inventoryTrackingEnabled = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TerminalConfigsCompanion.insert(
                terminalId: terminalId,
                storeName: storeName,
                branchCode: branchCode,
                registerLabel: registerLabel,
                currencyCode: currencyCode,
                moneySettingsJson: moneySettingsJson,
                bookingHoursJson: bookingHoursJson,
                defaultFloatMinor: defaultFloatMinor,
                inventoryTrackingEnabled: inventoryTrackingEnabled,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$TerminalConfigsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({currencyCode = false, shiftSessionsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (shiftSessionsRefs) db.shiftSessions],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (currencyCode) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.currencyCode,
                                referencedTable: $$TerminalConfigsTableReferences
                                    ._currencyCodeTable(db),
                                referencedColumn: $$TerminalConfigsTableReferences
                                    ._currencyCodeTable(db)
                                    .code,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (shiftSessionsRefs)
                    await $_getPrefetchedData<
                      TerminalConfigRow,
                      $TerminalConfigsTable,
                      ShiftSessionRow
                    >(
                      currentTable: table,
                      referencedTable: $$TerminalConfigsTableReferences._shiftSessionsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TerminalConfigsTableReferences(db, table, p0).shiftSessionsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.terminalId == item.terminalId),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TerminalConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $TerminalConfigsTable,
      TerminalConfigRow,
      $$TerminalConfigsTableFilterComposer,
      $$TerminalConfigsTableOrderingComposer,
      $$TerminalConfigsTableAnnotationComposer,
      $$TerminalConfigsTableCreateCompanionBuilder,
      $$TerminalConfigsTableUpdateCompanionBuilder,
      (TerminalConfigRow, $$TerminalConfigsTableReferences),
      TerminalConfigRow,
      PrefetchHooks Function({bool currencyCode, bool shiftSessionsRefs})
    >;
typedef $$OperatorsTableCreateCompanionBuilder =
    OperatorsCompanion Function({
      required String id,
      required String displayName,
      required String shortName,
      required OperatorRole role,
      required String pinHash,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$OperatorsTableUpdateCompanionBuilder =
    OperatorsCompanion Function({
      Value<String> id,
      Value<String> displayName,
      Value<String> shortName,
      Value<OperatorRole> role,
      Value<String> pinHash,
      Value<bool> isActive,
      Value<int> rowid,
    });

final class $$OperatorsTableReferences
    extends BaseReferences<_$PosDatabase, $OperatorsTable, OperatorRow> {
  $$OperatorsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ShiftSessionsTable, List<ShiftSessionRow>> _ownedShiftSessionsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shiftSessions,
    aliasName: $_aliasNameGenerator(db.operators.id, db.shiftSessions.ownerOperatorId),
  );

  $$ShiftSessionsTableProcessedTableManager get ownedShiftSessions {
    final manager = $$ShiftSessionsTableTableManager(
      $_db,
      $_db.shiftSessions,
    ).filter((f) => f.ownerOperatorId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ownedShiftSessionsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ShiftSessionsTable, List<ShiftSessionRow>> _activeShiftSessionsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.shiftSessions,
    aliasName: $_aliasNameGenerator(db.operators.id, db.shiftSessions.activeOperatorId),
  );

  $$ShiftSessionsTableProcessedTableManager get activeShiftSessions {
    final manager = $$ShiftSessionsTableTableManager(
      $_db,
      $_db.shiftSessions,
    ).filter((f) => f.activeOperatorId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_activeShiftSessionsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$OrdersTable, List<OrderRow>> _resellerOrdersTable(_$PosDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.orders,
        aliasName: $_aliasNameGenerator(db.operators.id, db.orders.resellerId),
      );

  $$OrdersTableProcessedTableManager get resellerOrders {
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.resellerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_resellerOrdersTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$OrdersTable, List<OrderRow>> _operatedOrdersTable(_$PosDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.orders,
        aliasName: $_aliasNameGenerator(db.operators.id, db.orders.operatorId),
      );

  $$OrdersTableProcessedTableManager get operatedOrders {
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.operatorId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_operatedOrdersTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$RefundRecordsTable, List<RefundRecordRow>> _refundRecordsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.refundRecords,
    aliasName: $_aliasNameGenerator(db.operators.id, db.refundRecords.authorizedBySupervisorId),
  );

  $$RefundRecordsTableProcessedTableManager get refundRecordsRefs {
    final manager = $$RefundRecordsTableTableManager(
      $_db,
      $_db.refundRecords,
    ).filter((f) => f.authorizedBySupervisorId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_refundRecordsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$OperatorsTableFilterComposer extends Composer<_$PosDatabase, $OperatorsTable> {
  $$OperatorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shortName =>
      $composableBuilder(column: $table.shortName, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<OperatorRole, OperatorRole, String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get pinHash =>
      $composableBuilder(column: $table.pinHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnFilters(column));

  Expression<bool> ownedShiftSessions(
    Expression<bool> Function($$ShiftSessionsTableFilterComposer f) f,
  ) {
    final $$ShiftSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.ownerOperatorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableFilterComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> activeShiftSessions(
    Expression<bool> Function($$ShiftSessionsTableFilterComposer f) f,
  ) {
    final $$ShiftSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.activeOperatorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableFilterComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> resellerOrders(Expression<bool> Function($$OrdersTableFilterComposer f) f) {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.resellerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> operatedOrders(Expression<bool> Function($$OrdersTableFilterComposer f) f) {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.operatorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> refundRecordsRefs(
    Expression<bool> Function($$RefundRecordsTableFilterComposer f) f,
  ) {
    final $$RefundRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.authorizedBySupervisorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableFilterComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OperatorsTableOrderingComposer extends Composer<_$PosDatabase, $OperatorsTable> {
  $$OperatorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shortName =>
      $composableBuilder(column: $table.shortName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pinHash =>
      $composableBuilder(column: $table.pinHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnOrderings(column));
}

class $$OperatorsTableAnnotationComposer extends Composer<_$PosDatabase, $OperatorsTable> {
  $$OperatorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName =>
      $composableBuilder(column: $table.displayName, builder: (column) => column);

  GeneratedColumn<String> get shortName =>
      $composableBuilder(column: $table.shortName, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OperatorRole, String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get pinHash =>
      $composableBuilder(column: $table.pinHash, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  Expression<T> ownedShiftSessions<T extends Object>(
    Expression<T> Function($$ShiftSessionsTableAnnotationComposer a) f,
  ) {
    final $$ShiftSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.ownerOperatorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> activeShiftSessions<T extends Object>(
    Expression<T> Function($$ShiftSessionsTableAnnotationComposer a) f,
  ) {
    final $$ShiftSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.activeOperatorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> resellerOrders<T extends Object>(
    Expression<T> Function($$OrdersTableAnnotationComposer a) f,
  ) {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.resellerId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> operatedOrders<T extends Object>(
    Expression<T> Function($$OrdersTableAnnotationComposer a) f,
  ) {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.operatorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> refundRecordsRefs<T extends Object>(
    Expression<T> Function($$RefundRecordsTableAnnotationComposer a) f,
  ) {
    final $$RefundRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.authorizedBySupervisorId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OperatorsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $OperatorsTable,
          OperatorRow,
          $$OperatorsTableFilterComposer,
          $$OperatorsTableOrderingComposer,
          $$OperatorsTableAnnotationComposer,
          $$OperatorsTableCreateCompanionBuilder,
          $$OperatorsTableUpdateCompanionBuilder,
          (OperatorRow, $$OperatorsTableReferences),
          OperatorRow,
          PrefetchHooks Function({
            bool ownedShiftSessions,
            bool activeShiftSessions,
            bool resellerOrders,
            bool operatedOrders,
            bool refundRecordsRefs,
          })
        > {
  $$OperatorsTableTableManager(_$PosDatabase db, $OperatorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OperatorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OperatorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OperatorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> shortName = const Value.absent(),
                Value<OperatorRole> role = const Value.absent(),
                Value<String> pinHash = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OperatorsCompanion(
                id: id,
                displayName: displayName,
                shortName: shortName,
                role: role,
                pinHash: pinHash,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                required String shortName,
                required OperatorRole role,
                required String pinHash,
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OperatorsCompanion.insert(
                id: id,
                displayName: displayName,
                shortName: shortName,
                role: role,
                pinHash: pinHash,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$OperatorsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                ownedShiftSessions = false,
                activeShiftSessions = false,
                resellerOrders = false,
                operatedOrders = false,
                refundRecordsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ownedShiftSessions) db.shiftSessions,
                    if (activeShiftSessions) db.shiftSessions,
                    if (resellerOrders) db.orders,
                    if (operatedOrders) db.orders,
                    if (refundRecordsRefs) db.refundRecords,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ownedShiftSessions)
                        await $_getPrefetchedData<OperatorRow, $OperatorsTable, ShiftSessionRow>(
                          currentTable: table,
                          referencedTable: $$OperatorsTableReferences._ownedShiftSessionsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OperatorsTableReferences(db, table, p0).ownedShiftSessions,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.ownerOperatorId == item.id),
                          typedResults: items,
                        ),
                      if (activeShiftSessions)
                        await $_getPrefetchedData<OperatorRow, $OperatorsTable, ShiftSessionRow>(
                          currentTable: table,
                          referencedTable: $$OperatorsTableReferences._activeShiftSessionsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OperatorsTableReferences(db, table, p0).activeShiftSessions,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.activeOperatorId == item.id),
                          typedResults: items,
                        ),
                      if (resellerOrders)
                        await $_getPrefetchedData<OperatorRow, $OperatorsTable, OrderRow>(
                          currentTable: table,
                          referencedTable: $$OperatorsTableReferences._resellerOrdersTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OperatorsTableReferences(db, table, p0).resellerOrders,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.resellerId == item.id),
                          typedResults: items,
                        ),
                      if (operatedOrders)
                        await $_getPrefetchedData<OperatorRow, $OperatorsTable, OrderRow>(
                          currentTable: table,
                          referencedTable: $$OperatorsTableReferences._operatedOrdersTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OperatorsTableReferences(db, table, p0).operatedOrders,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.operatorId == item.id),
                          typedResults: items,
                        ),
                      if (refundRecordsRefs)
                        await $_getPrefetchedData<OperatorRow, $OperatorsTable, RefundRecordRow>(
                          currentTable: table,
                          referencedTable: $$OperatorsTableReferences._refundRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OperatorsTableReferences(db, table, p0).refundRecordsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.authorizedBySupervisorId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$OperatorsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $OperatorsTable,
      OperatorRow,
      $$OperatorsTableFilterComposer,
      $$OperatorsTableOrderingComposer,
      $$OperatorsTableAnnotationComposer,
      $$OperatorsTableCreateCompanionBuilder,
      $$OperatorsTableUpdateCompanionBuilder,
      (OperatorRow, $$OperatorsTableReferences),
      OperatorRow,
      PrefetchHooks Function({
        bool ownedShiftSessions,
        bool activeShiftSessions,
        bool resellerOrders,
        bool operatedOrders,
        bool refundRecordsRefs,
      })
    >;
typedef $$CatalogCategoriesTableCreateCompanionBuilder =
    CatalogCategoriesCompanion Function({
      required String id,
      required String name,
      Value<int> rowid,
    });
typedef $$CatalogCategoriesTableUpdateCompanionBuilder =
    CatalogCategoriesCompanion Function({Value<String> id, Value<String> name, Value<int> rowid});

class $$CatalogCategoriesTableFilterComposer
    extends Composer<_$PosDatabase, $CatalogCategoriesTable> {
  $$CatalogCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));
}

class $$CatalogCategoriesTableOrderingComposer
    extends Composer<_$PosDatabase, $CatalogCategoriesTable> {
  $$CatalogCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));
}

class $$CatalogCategoriesTableAnnotationComposer
    extends Composer<_$PosDatabase, $CatalogCategoriesTable> {
  $$CatalogCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$CatalogCategoriesTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $CatalogCategoriesTable,
          CatalogCategoryRow,
          $$CatalogCategoriesTableFilterComposer,
          $$CatalogCategoriesTableOrderingComposer,
          $$CatalogCategoriesTableAnnotationComposer,
          $$CatalogCategoriesTableCreateCompanionBuilder,
          $$CatalogCategoriesTableUpdateCompanionBuilder,
          (
            CatalogCategoryRow,
            BaseReferences<_$PosDatabase, $CatalogCategoriesTable, CatalogCategoryRow>,
          ),
          CatalogCategoryRow,
          PrefetchHooks Function()
        > {
  $$CatalogCategoriesTableTableManager(_$PosDatabase db, $CatalogCategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogCategoriesCompanion(id: id, name: name, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<int> rowid = const Value.absent(),
              }) => CatalogCategoriesCompanion.insert(id: id, name: name, rowid: rowid),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CatalogCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $CatalogCategoriesTable,
      CatalogCategoryRow,
      $$CatalogCategoriesTableFilterComposer,
      $$CatalogCategoriesTableOrderingComposer,
      $$CatalogCategoriesTableAnnotationComposer,
      $$CatalogCategoriesTableCreateCompanionBuilder,
      $$CatalogCategoriesTableUpdateCompanionBuilder,
      (
        CatalogCategoryRow,
        BaseReferences<_$PosDatabase, $CatalogCategoriesTable, CatalogCategoryRow>,
      ),
      CatalogCategoryRow,
      PrefetchHooks Function()
    >;
typedef $$CatalogItemsTableCreateCompanionBuilder =
    CatalogItemsCompanion Function({
      required String id,
      required String sku,
      required String name,
      required String categoryId,
      required String categoryName,
      required String currencyCode,
      required int unitPriceMinor,
      Value<String?> thumbnailUrl,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$CatalogItemsTableUpdateCompanionBuilder =
    CatalogItemsCompanion Function({
      Value<String> id,
      Value<String> sku,
      Value<String> name,
      Value<String> categoryId,
      Value<String> categoryName,
      Value<String> currencyCode,
      Value<int> unitPriceMinor,
      Value<String?> thumbnailUrl,
      Value<bool> isActive,
      Value<int> rowid,
    });

final class $$CatalogItemsTableReferences
    extends BaseReferences<_$PosDatabase, $CatalogItemsTable, CatalogItemRow> {
  $$CatalogItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.catalogItems.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$OrderLineItemsTable, List<OrderLineItemRow>> _orderLineItemsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.orderLineItems,
    aliasName: $_aliasNameGenerator(db.catalogItems.id, db.orderLineItems.catalogItemId),
  );

  $$OrderLineItemsTableProcessedTableManager get orderLineItemsRefs {
    final manager = $$OrderLineItemsTableTableManager(
      $_db,
      $_db.orderLineItems,
    ).filter((f) => f.catalogItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_orderLineItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$CatalogItemsTableFilterComposer extends Composer<_$PosDatabase, $CatalogItemsTable> {
  $$CatalogItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categoryName =>
      $composableBuilder(column: $table.categoryName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unitPriceMinor =>
      $composableBuilder(column: $table.unitPriceMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get thumbnailUrl =>
      $composableBuilder(column: $table.thumbnailUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnFilters(column));

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> orderLineItemsRefs(
    Expression<bool> Function($$OrderLineItemsTableFilterComposer f) f,
  ) {
    final $$OrderLineItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderLineItems,
      getReferencedColumn: (t) => t.catalogItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrderLineItemsTableFilterComposer(
            $db: $db,
            $table: $db.orderLineItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogItemsTableOrderingComposer extends Composer<_$PosDatabase, $CatalogItemsTable> {
  $$CatalogItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categoryName =>
      $composableBuilder(column: $table.categoryName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailUrl =>
      $composableBuilder(column: $table.thumbnailUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => ColumnOrderings(column));

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogItemsTableAnnotationComposer extends Composer<_$PosDatabase, $CatalogItemsTable> {
  $$CatalogItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get categoryId =>
      $composableBuilder(column: $table.categoryId, builder: (column) => column);

  GeneratedColumn<String> get categoryName =>
      $composableBuilder(column: $table.categoryName, builder: (column) => column);

  GeneratedColumn<int> get unitPriceMinor =>
      $composableBuilder(column: $table.unitPriceMinor, builder: (column) => column);

  GeneratedColumn<String> get thumbnailUrl =>
      $composableBuilder(column: $table.thumbnailUrl, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> orderLineItemsRefs<T extends Object>(
    Expression<T> Function($$OrderLineItemsTableAnnotationComposer a) f,
  ) {
    final $$OrderLineItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderLineItems,
      getReferencedColumn: (t) => t.catalogItemId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrderLineItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.orderLineItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogItemsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $CatalogItemsTable,
          CatalogItemRow,
          $$CatalogItemsTableFilterComposer,
          $$CatalogItemsTableOrderingComposer,
          $$CatalogItemsTableAnnotationComposer,
          $$CatalogItemsTableCreateCompanionBuilder,
          $$CatalogItemsTableUpdateCompanionBuilder,
          (CatalogItemRow, $$CatalogItemsTableReferences),
          CatalogItemRow,
          PrefetchHooks Function({bool currencyCode, bool orderLineItemsRefs})
        > {
  $$CatalogItemsTableTableManager(_$PosDatabase db, $CatalogItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CatalogItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CatalogItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sku = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> categoryName = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> unitPriceMinor = const Value.absent(),
                Value<String?> thumbnailUrl = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogItemsCompanion(
                id: id,
                sku: sku,
                name: name,
                categoryId: categoryId,
                categoryName: categoryName,
                currencyCode: currencyCode,
                unitPriceMinor: unitPriceMinor,
                thumbnailUrl: thumbnailUrl,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sku,
                required String name,
                required String categoryId,
                required String categoryName,
                required String currencyCode,
                required int unitPriceMinor,
                Value<String?> thumbnailUrl = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CatalogItemsCompanion.insert(
                id: id,
                sku: sku,
                name: name,
                categoryId: categoryId,
                categoryName: categoryName,
                currencyCode: currencyCode,
                unitPriceMinor: unitPriceMinor,
                thumbnailUrl: thumbnailUrl,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$CatalogItemsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({currencyCode = false, orderLineItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (orderLineItemsRefs) db.orderLineItems],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (currencyCode) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.currencyCode,
                                referencedTable: $$CatalogItemsTableReferences._currencyCodeTable(
                                  db,
                                ),
                                referencedColumn: $$CatalogItemsTableReferences
                                    ._currencyCodeTable(db)
                                    .code,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (orderLineItemsRefs)
                    await $_getPrefetchedData<CatalogItemRow, $CatalogItemsTable, OrderLineItemRow>(
                      currentTable: table,
                      referencedTable: $$CatalogItemsTableReferences._orderLineItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CatalogItemsTableReferences(db, table, p0).orderLineItemsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.catalogItemId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CatalogItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $CatalogItemsTable,
      CatalogItemRow,
      $$CatalogItemsTableFilterComposer,
      $$CatalogItemsTableOrderingComposer,
      $$CatalogItemsTableAnnotationComposer,
      $$CatalogItemsTableCreateCompanionBuilder,
      $$CatalogItemsTableUpdateCompanionBuilder,
      (CatalogItemRow, $$CatalogItemsTableReferences),
      CatalogItemRow,
      PrefetchHooks Function({bool currencyCode, bool orderLineItemsRefs})
    >;
typedef $$ShiftSessionsTableCreateCompanionBuilder =
    ShiftSessionsCompanion Function({
      required String id,
      required String terminalId,
      required int batchNumber,
      required BatchStatus batchStatus,
      required String ownerOperatorId,
      required String activeOperatorId,
      required String currencyCode,
      required int openingFloatMinor,
      required ShiftStatus status,
      required int openedAtServerMs,
      required int openedAtMonotonicMs,
      Value<int?> closedAtServerMs,
      Value<int> rowid,
    });
typedef $$ShiftSessionsTableUpdateCompanionBuilder =
    ShiftSessionsCompanion Function({
      Value<String> id,
      Value<String> terminalId,
      Value<int> batchNumber,
      Value<BatchStatus> batchStatus,
      Value<String> ownerOperatorId,
      Value<String> activeOperatorId,
      Value<String> currencyCode,
      Value<int> openingFloatMinor,
      Value<ShiftStatus> status,
      Value<int> openedAtServerMs,
      Value<int> openedAtMonotonicMs,
      Value<int?> closedAtServerMs,
      Value<int> rowid,
    });

final class $$ShiftSessionsTableReferences
    extends BaseReferences<_$PosDatabase, $ShiftSessionsTable, ShiftSessionRow> {
  $$ShiftSessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TerminalConfigsTable _terminalIdTable(_$PosDatabase db) => db.terminalConfigs.createAlias(
    $_aliasNameGenerator(db.shiftSessions.terminalId, db.terminalConfigs.terminalId),
  );

  $$TerminalConfigsTableProcessedTableManager get terminalId {
    final $_column = $_itemColumn<String>('terminal_id')!;

    final manager = $$TerminalConfigsTableTableManager(
      $_db,
      $_db.terminalConfigs,
    ).filter((f) => f.terminalId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_terminalIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $OperatorsTable _ownerOperatorIdTable(_$PosDatabase db) => db.operators.createAlias(
    $_aliasNameGenerator(db.shiftSessions.ownerOperatorId, db.operators.id),
  );

  $$OperatorsTableProcessedTableManager get ownerOperatorId {
    final $_column = $_itemColumn<String>('owner_operator_id')!;

    final manager = $$OperatorsTableTableManager(
      $_db,
      $_db.operators,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerOperatorIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $OperatorsTable _activeOperatorIdTable(_$PosDatabase db) => db.operators.createAlias(
    $_aliasNameGenerator(db.shiftSessions.activeOperatorId, db.operators.id),
  );

  $$OperatorsTableProcessedTableManager get activeOperatorId {
    final $_column = $_itemColumn<String>('active_operator_id')!;

    final manager = $$OperatorsTableTableManager(
      $_db,
      $_db.operators,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_activeOperatorIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.shiftSessions.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$OrdersTable, List<OrderRow>> _ordersRefsTable(_$PosDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.orders,
        aliasName: $_aliasNameGenerator(db.shiftSessions.id, db.orders.shiftId),
      );

  $$OrdersTableProcessedTableManager get ordersRefs {
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.shiftId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ordersRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$EodReconciliationsTable, List<EodReconciliationRow>>
  _eodReconciliationsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.eodReconciliations,
    aliasName: $_aliasNameGenerator(db.shiftSessions.id, db.eodReconciliations.shiftId),
  );

  $$EodReconciliationsTableProcessedTableManager get eodReconciliationsRefs {
    final manager = $$EodReconciliationsTableTableManager(
      $_db,
      $_db.eodReconciliations,
    ).filter((f) => f.shiftId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_eodReconciliationsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$ShiftSessionsTableFilterComposer extends Composer<_$PosDatabase, $ShiftSessionsTable> {
  $$ShiftSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get batchNumber =>
      $composableBuilder(column: $table.batchNumber, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<BatchStatus, BatchStatus, String> get batchStatus =>
      $composableBuilder(
        column: $table.batchStatus,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get openingFloatMinor => $composableBuilder(
    column: $table.openingFloatMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ShiftStatus, ShiftStatus, String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get openedAtServerMs => $composableBuilder(
    column: $table.openedAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openedAtMonotonicMs => $composableBuilder(
    column: $table.openedAtMonotonicMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get closedAtServerMs => $composableBuilder(
    column: $table.closedAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$TerminalConfigsTableFilterComposer get terminalId {
    final $$TerminalConfigsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.terminalId,
      referencedTable: $db.terminalConfigs,
      getReferencedColumn: (t) => t.terminalId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TerminalConfigsTableFilterComposer(
            $db: $db,
            $table: $db.terminalConfigs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableFilterComposer get ownerOperatorId {
    final $$OperatorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerOperatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableFilterComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableFilterComposer get activeOperatorId {
    final $$OperatorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activeOperatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableFilterComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> ordersRefs(Expression<bool> Function($$OrdersTableFilterComposer f) f) {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.shiftId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> eodReconciliationsRefs(
    Expression<bool> Function($$EodReconciliationsTableFilterComposer f) f,
  ) {
    final $$EodReconciliationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.eodReconciliations,
      getReferencedColumn: (t) => t.shiftId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$EodReconciliationsTableFilterComposer(
            $db: $db,
            $table: $db.eodReconciliations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShiftSessionsTableOrderingComposer extends Composer<_$PosDatabase, $ShiftSessionsTable> {
  $$ShiftSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get batchNumber =>
      $composableBuilder(column: $table.batchNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get batchStatus =>
      $composableBuilder(column: $table.batchStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get openingFloatMinor => $composableBuilder(
    column: $table.openingFloatMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get openedAtServerMs => $composableBuilder(
    column: $table.openedAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAtMonotonicMs => $composableBuilder(
    column: $table.openedAtMonotonicMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closedAtServerMs => $composableBuilder(
    column: $table.closedAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$TerminalConfigsTableOrderingComposer get terminalId {
    final $$TerminalConfigsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.terminalId,
      referencedTable: $db.terminalConfigs,
      getReferencedColumn: (t) => t.terminalId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TerminalConfigsTableOrderingComposer(
            $db: $db,
            $table: $db.terminalConfigs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableOrderingComposer get ownerOperatorId {
    final $$OperatorsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerOperatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableOrderingComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableOrderingComposer get activeOperatorId {
    final $$OperatorsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activeOperatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableOrderingComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ShiftSessionsTableAnnotationComposer extends Composer<_$PosDatabase, $ShiftSessionsTable> {
  $$ShiftSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get batchNumber =>
      $composableBuilder(column: $table.batchNumber, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BatchStatus, String> get batchStatus =>
      $composableBuilder(column: $table.batchStatus, builder: (column) => column);

  GeneratedColumn<int> get openingFloatMinor =>
      $composableBuilder(column: $table.openingFloatMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ShiftStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get openedAtServerMs =>
      $composableBuilder(column: $table.openedAtServerMs, builder: (column) => column);

  GeneratedColumn<int> get openedAtMonotonicMs =>
      $composableBuilder(column: $table.openedAtMonotonicMs, builder: (column) => column);

  GeneratedColumn<int> get closedAtServerMs =>
      $composableBuilder(column: $table.closedAtServerMs, builder: (column) => column);

  $$TerminalConfigsTableAnnotationComposer get terminalId {
    final $$TerminalConfigsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.terminalId,
      referencedTable: $db.terminalConfigs,
      getReferencedColumn: (t) => t.terminalId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$TerminalConfigsTableAnnotationComposer(
            $db: $db,
            $table: $db.terminalConfigs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableAnnotationComposer get ownerOperatorId {
    final $$OperatorsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerOperatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableAnnotationComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableAnnotationComposer get activeOperatorId {
    final $$OperatorsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activeOperatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableAnnotationComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> ordersRefs<T extends Object>(
    Expression<T> Function($$OrdersTableAnnotationComposer a) f,
  ) {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.shiftId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> eodReconciliationsRefs<T extends Object>(
    Expression<T> Function($$EodReconciliationsTableAnnotationComposer a) f,
  ) {
    final $$EodReconciliationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.eodReconciliations,
      getReferencedColumn: (t) => t.shiftId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$EodReconciliationsTableAnnotationComposer(
            $db: $db,
            $table: $db.eodReconciliations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ShiftSessionsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $ShiftSessionsTable,
          ShiftSessionRow,
          $$ShiftSessionsTableFilterComposer,
          $$ShiftSessionsTableOrderingComposer,
          $$ShiftSessionsTableAnnotationComposer,
          $$ShiftSessionsTableCreateCompanionBuilder,
          $$ShiftSessionsTableUpdateCompanionBuilder,
          (ShiftSessionRow, $$ShiftSessionsTableReferences),
          ShiftSessionRow,
          PrefetchHooks Function({
            bool terminalId,
            bool ownerOperatorId,
            bool activeOperatorId,
            bool currencyCode,
            bool ordersRefs,
            bool eodReconciliationsRefs,
          })
        > {
  $$ShiftSessionsTableTableManager(_$PosDatabase db, $ShiftSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ShiftSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShiftSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShiftSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> terminalId = const Value.absent(),
                Value<int> batchNumber = const Value.absent(),
                Value<BatchStatus> batchStatus = const Value.absent(),
                Value<String> ownerOperatorId = const Value.absent(),
                Value<String> activeOperatorId = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> openingFloatMinor = const Value.absent(),
                Value<ShiftStatus> status = const Value.absent(),
                Value<int> openedAtServerMs = const Value.absent(),
                Value<int> openedAtMonotonicMs = const Value.absent(),
                Value<int?> closedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftSessionsCompanion(
                id: id,
                terminalId: terminalId,
                batchNumber: batchNumber,
                batchStatus: batchStatus,
                ownerOperatorId: ownerOperatorId,
                activeOperatorId: activeOperatorId,
                currencyCode: currencyCode,
                openingFloatMinor: openingFloatMinor,
                status: status,
                openedAtServerMs: openedAtServerMs,
                openedAtMonotonicMs: openedAtMonotonicMs,
                closedAtServerMs: closedAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String terminalId,
                required int batchNumber,
                required BatchStatus batchStatus,
                required String ownerOperatorId,
                required String activeOperatorId,
                required String currencyCode,
                required int openingFloatMinor,
                required ShiftStatus status,
                required int openedAtServerMs,
                required int openedAtMonotonicMs,
                Value<int?> closedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShiftSessionsCompanion.insert(
                id: id,
                terminalId: terminalId,
                batchNumber: batchNumber,
                batchStatus: batchStatus,
                ownerOperatorId: ownerOperatorId,
                activeOperatorId: activeOperatorId,
                currencyCode: currencyCode,
                openingFloatMinor: openingFloatMinor,
                status: status,
                openedAtServerMs: openedAtServerMs,
                openedAtMonotonicMs: openedAtMonotonicMs,
                closedAtServerMs: closedAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$ShiftSessionsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                terminalId = false,
                ownerOperatorId = false,
                activeOperatorId = false,
                currencyCode = false,
                ordersRefs = false,
                eodReconciliationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ordersRefs) db.orders,
                    if (eodReconciliationsRefs) db.eodReconciliations,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (terminalId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.terminalId,
                                    referencedTable: $$ShiftSessionsTableReferences
                                        ._terminalIdTable(db),
                                    referencedColumn: $$ShiftSessionsTableReferences
                                        ._terminalIdTable(db)
                                        .terminalId,
                                  )
                                  as T;
                        }
                        if (ownerOperatorId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.ownerOperatorId,
                                    referencedTable: $$ShiftSessionsTableReferences
                                        ._ownerOperatorIdTable(db),
                                    referencedColumn: $$ShiftSessionsTableReferences
                                        ._ownerOperatorIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (activeOperatorId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.activeOperatorId,
                                    referencedTable: $$ShiftSessionsTableReferences
                                        ._activeOperatorIdTable(db),
                                    referencedColumn: $$ShiftSessionsTableReferences
                                        ._activeOperatorIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (currencyCode) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.currencyCode,
                                    referencedTable: $$ShiftSessionsTableReferences
                                        ._currencyCodeTable(db),
                                    referencedColumn: $$ShiftSessionsTableReferences
                                        ._currencyCodeTable(db)
                                        .code,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ordersRefs)
                        await $_getPrefetchedData<ShiftSessionRow, $ShiftSessionsTable, OrderRow>(
                          currentTable: table,
                          referencedTable: $$ShiftSessionsTableReferences._ordersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftSessionsTableReferences(db, table, p0).ordersRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.shiftId == item.id),
                          typedResults: items,
                        ),
                      if (eodReconciliationsRefs)
                        await $_getPrefetchedData<
                          ShiftSessionRow,
                          $ShiftSessionsTable,
                          EodReconciliationRow
                        >(
                          currentTable: table,
                          referencedTable: $$ShiftSessionsTableReferences
                              ._eodReconciliationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShiftSessionsTableReferences(db, table, p0).eodReconciliationsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.shiftId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ShiftSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $ShiftSessionsTable,
      ShiftSessionRow,
      $$ShiftSessionsTableFilterComposer,
      $$ShiftSessionsTableOrderingComposer,
      $$ShiftSessionsTableAnnotationComposer,
      $$ShiftSessionsTableCreateCompanionBuilder,
      $$ShiftSessionsTableUpdateCompanionBuilder,
      (ShiftSessionRow, $$ShiftSessionsTableReferences),
      ShiftSessionRow,
      PrefetchHooks Function({
        bool terminalId,
        bool ownerOperatorId,
        bool activeOperatorId,
        bool currencyCode,
        bool ordersRefs,
        bool eodReconciliationsRefs,
      })
    >;
typedef $$OrdersTableCreateCompanionBuilder =
    OrdersCompanion Function({
      required String id,
      required String receiptNumber,
      Value<String?> shiftId,
      Value<String?> resellerId,
      required String operatorId,
      Value<String?> note,
      Value<String?> heldCouponJson,
      Value<String?> heldBookingJson,
      Value<String?> resellerBookingJson,
      Value<String?> resellerBookingCode,
      required String currencyCode,
      required String taxLabel,
      required int taxBasisPoints,
      required int subtotalMinor,
      required DiscountMode discountMode,
      required int discountMinor,
      required int netTaxableMinor,
      required int taxMinor,
      required int cashRoundingMinor,
      required int mdrMinor,
      Value<int?> depositPaidMinor,
      required int totalMinor,
      required int refundableRemainingMinor,
      required OrderStatus status,
      Value<int> version,
      required int createdAtServerMs,
      required int updatedAtServerMs,
      Value<int> rowid,
    });
typedef $$OrdersTableUpdateCompanionBuilder =
    OrdersCompanion Function({
      Value<String> id,
      Value<String> receiptNumber,
      Value<String?> shiftId,
      Value<String?> resellerId,
      Value<String> operatorId,
      Value<String?> note,
      Value<String?> heldCouponJson,
      Value<String?> heldBookingJson,
      Value<String?> resellerBookingJson,
      Value<String?> resellerBookingCode,
      Value<String> currencyCode,
      Value<String> taxLabel,
      Value<int> taxBasisPoints,
      Value<int> subtotalMinor,
      Value<DiscountMode> discountMode,
      Value<int> discountMinor,
      Value<int> netTaxableMinor,
      Value<int> taxMinor,
      Value<int> cashRoundingMinor,
      Value<int> mdrMinor,
      Value<int?> depositPaidMinor,
      Value<int> totalMinor,
      Value<int> refundableRemainingMinor,
      Value<OrderStatus> status,
      Value<int> version,
      Value<int> createdAtServerMs,
      Value<int> updatedAtServerMs,
      Value<int> rowid,
    });

final class $$OrdersTableReferences extends BaseReferences<_$PosDatabase, $OrdersTable, OrderRow> {
  $$OrdersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ShiftSessionsTable _shiftIdTable(_$PosDatabase db) =>
      db.shiftSessions.createAlias($_aliasNameGenerator(db.orders.shiftId, db.shiftSessions.id));

  $$ShiftSessionsTableProcessedTableManager? get shiftId {
    final $_column = $_itemColumn<String>('shift_id');
    if ($_column == null) return null;
    final manager = $$ShiftSessionsTableTableManager(
      $_db,
      $_db.shiftSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shiftIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $OperatorsTable _resellerIdTable(_$PosDatabase db) =>
      db.operators.createAlias($_aliasNameGenerator(db.orders.resellerId, db.operators.id));

  $$OperatorsTableProcessedTableManager? get resellerId {
    final $_column = $_itemColumn<String>('reseller_id');
    if ($_column == null) return null;
    final manager = $$OperatorsTableTableManager(
      $_db,
      $_db.operators,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_resellerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $OperatorsTable _operatorIdTable(_$PosDatabase db) =>
      db.operators.createAlias($_aliasNameGenerator(db.orders.operatorId, db.operators.id));

  $$OperatorsTableProcessedTableManager get operatorId {
    final $_column = $_itemColumn<String>('operator_id')!;

    final manager = $$OperatorsTableTableManager(
      $_db,
      $_db.operators,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_operatorIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) =>
      db.currencies.createAlias($_aliasNameGenerator(db.orders.currencyCode, db.currencies.code));

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$OrderLineItemsTable, List<OrderLineItemRow>> _orderLineItemsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.orderLineItems,
    aliasName: $_aliasNameGenerator(db.orders.id, db.orderLineItems.orderId),
  );

  $$OrderLineItemsTableProcessedTableManager get orderLineItemsRefs {
    final manager = $$OrderLineItemsTableTableManager(
      $_db,
      $_db.orderLineItems,
    ).filter((f) => f.orderId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_orderLineItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$PaymentLegsTable, List<PaymentLegRow>> _paymentLegsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.paymentLegs,
    aliasName: $_aliasNameGenerator(db.orders.id, db.paymentLegs.orderId),
  );

  $$PaymentLegsTableProcessedTableManager get paymentLegsRefs {
    final manager = $$PaymentLegsTableTableManager(
      $_db,
      $_db.paymentLegs,
    ).filter((f) => f.orderId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_paymentLegsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$LedgerEntriesTable, List<LedgerEntryRow>> _ledgerEntriesRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.ledgerEntries,
    aliasName: $_aliasNameGenerator(db.orders.id, db.ledgerEntries.orderId),
  );

  $$LedgerEntriesTableProcessedTableManager get ledgerEntriesRefs {
    final manager = $$LedgerEntriesTableTableManager(
      $_db,
      $_db.ledgerEntries,
    ).filter((f) => f.orderId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ledgerEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$RefundRecordsTable, List<RefundRecordRow>> _refundRecordsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.refundRecords,
    aliasName: $_aliasNameGenerator(db.orders.id, db.refundRecords.orderId),
  );

  $$RefundRecordsTableProcessedTableManager get refundRecordsRefs {
    final manager = $$RefundRecordsTableTableManager(
      $_db,
      $_db.refundRecords,
    ).filter((f) => f.orderId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_refundRecordsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ExceptionEventsTable, List<ExceptionEventRow>>
  _exceptionEventsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.exceptionEvents,
    aliasName: $_aliasNameGenerator(db.orders.id, db.exceptionEvents.orderId),
  );

  $$ExceptionEventsTableProcessedTableManager get exceptionEventsRefs {
    final manager = $$ExceptionEventsTableTableManager(
      $_db,
      $_db.exceptionEvents,
    ).filter((f) => f.orderId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_exceptionEventsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$OrdersTableFilterComposer extends Composer<_$PosDatabase, $OrdersTable> {
  $$OrdersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get receiptNumber =>
      $composableBuilder(column: $table.receiptNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get heldCouponJson =>
      $composableBuilder(column: $table.heldCouponJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get heldBookingJson => $composableBuilder(
    column: $table.heldBookingJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resellerBookingJson => $composableBuilder(
    column: $table.resellerBookingJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resellerBookingCode => $composableBuilder(
    column: $table.resellerBookingCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taxLabel =>
      $composableBuilder(column: $table.taxLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get taxBasisPoints =>
      $composableBuilder(column: $table.taxBasisPoints, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get subtotalMinor =>
      $composableBuilder(column: $table.subtotalMinor, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<DiscountMode, DiscountMode, String> get discountMode =>
      $composableBuilder(
        column: $table.discountMode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get discountMinor =>
      $composableBuilder(column: $table.discountMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get netTaxableMinor => $composableBuilder(
    column: $table.netTaxableMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxMinor =>
      $composableBuilder(column: $table.taxMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cashRoundingMinor => $composableBuilder(
    column: $table.cashRoundingMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mdrMinor =>
      $composableBuilder(column: $table.mdrMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get depositPaidMinor => $composableBuilder(
    column: $table.depositPaidMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalMinor =>
      $composableBuilder(column: $table.totalMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get refundableRemainingMinor => $composableBuilder(
    column: $table.refundableRemainingMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OrderStatus, OrderStatus, String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtServerMs => $composableBuilder(
    column: $table.updatedAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$ShiftSessionsTableFilterComposer get shiftId {
    final $$ShiftSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableFilterComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableFilterComposer get resellerId {
    final $$OperatorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.resellerId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableFilterComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableFilterComposer get operatorId {
    final $$OperatorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.operatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableFilterComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> orderLineItemsRefs(
    Expression<bool> Function($$OrderLineItemsTableFilterComposer f) f,
  ) {
    final $$OrderLineItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderLineItems,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrderLineItemsTableFilterComposer(
            $db: $db,
            $table: $db.orderLineItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> paymentLegsRefs(
    Expression<bool> Function($$PaymentLegsTableFilterComposer f) f,
  ) {
    final $$PaymentLegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableFilterComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ledgerEntriesRefs(
    Expression<bool> Function($$LedgerEntriesTableFilterComposer f) f,
  ) {
    final $$LedgerEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerEntriesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> refundRecordsRefs(
    Expression<bool> Function($$RefundRecordsTableFilterComposer f) f,
  ) {
    final $$RefundRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableFilterComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> exceptionEventsRefs(
    Expression<bool> Function($$ExceptionEventsTableFilterComposer f) f,
  ) {
    final $$ExceptionEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exceptionEvents,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExceptionEventsTableFilterComposer(
            $db: $db,
            $table: $db.exceptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OrdersTableOrderingComposer extends Composer<_$PosDatabase, $OrdersTable> {
  $$OrdersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get receiptNumber => $composableBuilder(
    column: $table.receiptNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get heldCouponJson => $composableBuilder(
    column: $table.heldCouponJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get heldBookingJson => $composableBuilder(
    column: $table.heldBookingJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resellerBookingJson => $composableBuilder(
    column: $table.resellerBookingJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resellerBookingCode => $composableBuilder(
    column: $table.resellerBookingCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taxLabel =>
      $composableBuilder(column: $table.taxLabel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get taxBasisPoints => $composableBuilder(
    column: $table.taxBasisPoints,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subtotalMinor => $composableBuilder(
    column: $table.subtotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get discountMode =>
      $composableBuilder(column: $table.discountMode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get discountMinor => $composableBuilder(
    column: $table.discountMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get netTaxableMinor => $composableBuilder(
    column: $table.netTaxableMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxMinor =>
      $composableBuilder(column: $table.taxMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cashRoundingMinor => $composableBuilder(
    column: $table.cashRoundingMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mdrMinor =>
      $composableBuilder(column: $table.mdrMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get depositPaidMinor => $composableBuilder(
    column: $table.depositPaidMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalMinor =>
      $composableBuilder(column: $table.totalMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get refundableRemainingMinor => $composableBuilder(
    column: $table.refundableRemainingMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtServerMs => $composableBuilder(
    column: $table.updatedAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShiftSessionsTableOrderingComposer get shiftId {
    final $$ShiftSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableOrderingComposer get resellerId {
    final $$OperatorsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.resellerId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableOrderingComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableOrderingComposer get operatorId {
    final $$OperatorsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.operatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableOrderingComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrdersTableAnnotationComposer extends Composer<_$PosDatabase, $OrdersTable> {
  $$OrdersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get receiptNumber =>
      $composableBuilder(column: $table.receiptNumber, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get heldCouponJson =>
      $composableBuilder(column: $table.heldCouponJson, builder: (column) => column);

  GeneratedColumn<String> get heldBookingJson =>
      $composableBuilder(column: $table.heldBookingJson, builder: (column) => column);

  GeneratedColumn<String> get resellerBookingJson =>
      $composableBuilder(column: $table.resellerBookingJson, builder: (column) => column);

  GeneratedColumn<String> get resellerBookingCode =>
      $composableBuilder(column: $table.resellerBookingCode, builder: (column) => column);

  GeneratedColumn<String> get taxLabel =>
      $composableBuilder(column: $table.taxLabel, builder: (column) => column);

  GeneratedColumn<int> get taxBasisPoints =>
      $composableBuilder(column: $table.taxBasisPoints, builder: (column) => column);

  GeneratedColumn<int> get subtotalMinor =>
      $composableBuilder(column: $table.subtotalMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DiscountMode, String> get discountMode =>
      $composableBuilder(column: $table.discountMode, builder: (column) => column);

  GeneratedColumn<int> get discountMinor =>
      $composableBuilder(column: $table.discountMinor, builder: (column) => column);

  GeneratedColumn<int> get netTaxableMinor =>
      $composableBuilder(column: $table.netTaxableMinor, builder: (column) => column);

  GeneratedColumn<int> get taxMinor =>
      $composableBuilder(column: $table.taxMinor, builder: (column) => column);

  GeneratedColumn<int> get cashRoundingMinor =>
      $composableBuilder(column: $table.cashRoundingMinor, builder: (column) => column);

  GeneratedColumn<int> get mdrMinor =>
      $composableBuilder(column: $table.mdrMinor, builder: (column) => column);

  GeneratedColumn<int> get depositPaidMinor =>
      $composableBuilder(column: $table.depositPaidMinor, builder: (column) => column);

  GeneratedColumn<int> get totalMinor =>
      $composableBuilder(column: $table.totalMinor, builder: (column) => column);

  GeneratedColumn<int> get refundableRemainingMinor =>
      $composableBuilder(column: $table.refundableRemainingMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OrderStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<int> get createdAtServerMs =>
      $composableBuilder(column: $table.createdAtServerMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtServerMs =>
      $composableBuilder(column: $table.updatedAtServerMs, builder: (column) => column);

  $$ShiftSessionsTableAnnotationComposer get shiftId {
    final $$ShiftSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableAnnotationComposer get resellerId {
    final $$OperatorsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.resellerId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableAnnotationComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableAnnotationComposer get operatorId {
    final $$OperatorsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.operatorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableAnnotationComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> orderLineItemsRefs<T extends Object>(
    Expression<T> Function($$OrderLineItemsTableAnnotationComposer a) f,
  ) {
    final $$OrderLineItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.orderLineItems,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrderLineItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.orderLineItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> paymentLegsRefs<T extends Object>(
    Expression<T> Function($$PaymentLegsTableAnnotationComposer a) f,
  ) {
    final $$PaymentLegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ledgerEntriesRefs<T extends Object>(
    Expression<T> Function($$LedgerEntriesTableAnnotationComposer a) f,
  ) {
    final $$LedgerEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> refundRecordsRefs<T extends Object>(
    Expression<T> Function($$RefundRecordsTableAnnotationComposer a) f,
  ) {
    final $$RefundRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> exceptionEventsRefs<T extends Object>(
    Expression<T> Function($$ExceptionEventsTableAnnotationComposer a) f,
  ) {
    final $$ExceptionEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exceptionEvents,
      getReferencedColumn: (t) => t.orderId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExceptionEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.exceptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$OrdersTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $OrdersTable,
          OrderRow,
          $$OrdersTableFilterComposer,
          $$OrdersTableOrderingComposer,
          $$OrdersTableAnnotationComposer,
          $$OrdersTableCreateCompanionBuilder,
          $$OrdersTableUpdateCompanionBuilder,
          (OrderRow, $$OrdersTableReferences),
          OrderRow,
          PrefetchHooks Function({
            bool shiftId,
            bool resellerId,
            bool operatorId,
            bool currencyCode,
            bool orderLineItemsRefs,
            bool paymentLegsRefs,
            bool ledgerEntriesRefs,
            bool refundRecordsRefs,
            bool exceptionEventsRefs,
          })
        > {
  $$OrdersTableTableManager(_$PosDatabase db, $OrdersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$OrdersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$OrdersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrdersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> receiptNumber = const Value.absent(),
                Value<String?> shiftId = const Value.absent(),
                Value<String?> resellerId = const Value.absent(),
                Value<String> operatorId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> heldCouponJson = const Value.absent(),
                Value<String?> heldBookingJson = const Value.absent(),
                Value<String?> resellerBookingJson = const Value.absent(),
                Value<String?> resellerBookingCode = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<String> taxLabel = const Value.absent(),
                Value<int> taxBasisPoints = const Value.absent(),
                Value<int> subtotalMinor = const Value.absent(),
                Value<DiscountMode> discountMode = const Value.absent(),
                Value<int> discountMinor = const Value.absent(),
                Value<int> netTaxableMinor = const Value.absent(),
                Value<int> taxMinor = const Value.absent(),
                Value<int> cashRoundingMinor = const Value.absent(),
                Value<int> mdrMinor = const Value.absent(),
                Value<int?> depositPaidMinor = const Value.absent(),
                Value<int> totalMinor = const Value.absent(),
                Value<int> refundableRemainingMinor = const Value.absent(),
                Value<OrderStatus> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> createdAtServerMs = const Value.absent(),
                Value<int> updatedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrdersCompanion(
                id: id,
                receiptNumber: receiptNumber,
                shiftId: shiftId,
                resellerId: resellerId,
                operatorId: operatorId,
                note: note,
                heldCouponJson: heldCouponJson,
                heldBookingJson: heldBookingJson,
                resellerBookingJson: resellerBookingJson,
                resellerBookingCode: resellerBookingCode,
                currencyCode: currencyCode,
                taxLabel: taxLabel,
                taxBasisPoints: taxBasisPoints,
                subtotalMinor: subtotalMinor,
                discountMode: discountMode,
                discountMinor: discountMinor,
                netTaxableMinor: netTaxableMinor,
                taxMinor: taxMinor,
                cashRoundingMinor: cashRoundingMinor,
                mdrMinor: mdrMinor,
                depositPaidMinor: depositPaidMinor,
                totalMinor: totalMinor,
                refundableRemainingMinor: refundableRemainingMinor,
                status: status,
                version: version,
                createdAtServerMs: createdAtServerMs,
                updatedAtServerMs: updatedAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String receiptNumber,
                Value<String?> shiftId = const Value.absent(),
                Value<String?> resellerId = const Value.absent(),
                required String operatorId,
                Value<String?> note = const Value.absent(),
                Value<String?> heldCouponJson = const Value.absent(),
                Value<String?> heldBookingJson = const Value.absent(),
                Value<String?> resellerBookingJson = const Value.absent(),
                Value<String?> resellerBookingCode = const Value.absent(),
                required String currencyCode,
                required String taxLabel,
                required int taxBasisPoints,
                required int subtotalMinor,
                required DiscountMode discountMode,
                required int discountMinor,
                required int netTaxableMinor,
                required int taxMinor,
                required int cashRoundingMinor,
                required int mdrMinor,
                Value<int?> depositPaidMinor = const Value.absent(),
                required int totalMinor,
                required int refundableRemainingMinor,
                required OrderStatus status,
                Value<int> version = const Value.absent(),
                required int createdAtServerMs,
                required int updatedAtServerMs,
                Value<int> rowid = const Value.absent(),
              }) => OrdersCompanion.insert(
                id: id,
                receiptNumber: receiptNumber,
                shiftId: shiftId,
                resellerId: resellerId,
                operatorId: operatorId,
                note: note,
                heldCouponJson: heldCouponJson,
                heldBookingJson: heldBookingJson,
                resellerBookingJson: resellerBookingJson,
                resellerBookingCode: resellerBookingCode,
                currencyCode: currencyCode,
                taxLabel: taxLabel,
                taxBasisPoints: taxBasisPoints,
                subtotalMinor: subtotalMinor,
                discountMode: discountMode,
                discountMinor: discountMinor,
                netTaxableMinor: netTaxableMinor,
                taxMinor: taxMinor,
                cashRoundingMinor: cashRoundingMinor,
                mdrMinor: mdrMinor,
                depositPaidMinor: depositPaidMinor,
                totalMinor: totalMinor,
                refundableRemainingMinor: refundableRemainingMinor,
                status: status,
                version: version,
                createdAtServerMs: createdAtServerMs,
                updatedAtServerMs: updatedAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) =>
              p0.map((e) => (e.readTable(table), $$OrdersTableReferences(db, table, e))).toList(),
          prefetchHooksCallback:
              ({
                shiftId = false,
                resellerId = false,
                operatorId = false,
                currencyCode = false,
                orderLineItemsRefs = false,
                paymentLegsRefs = false,
                ledgerEntriesRefs = false,
                refundRecordsRefs = false,
                exceptionEventsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (orderLineItemsRefs) db.orderLineItems,
                    if (paymentLegsRefs) db.paymentLegs,
                    if (ledgerEntriesRefs) db.ledgerEntries,
                    if (refundRecordsRefs) db.refundRecords,
                    if (exceptionEventsRefs) db.exceptionEvents,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (shiftId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.shiftId,
                                    referencedTable: $$OrdersTableReferences._shiftIdTable(db),
                                    referencedColumn: $$OrdersTableReferences._shiftIdTable(db).id,
                                  )
                                  as T;
                        }
                        if (resellerId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.resellerId,
                                    referencedTable: $$OrdersTableReferences._resellerIdTable(db),
                                    referencedColumn: $$OrdersTableReferences
                                        ._resellerIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (operatorId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.operatorId,
                                    referencedTable: $$OrdersTableReferences._operatorIdTable(db),
                                    referencedColumn: $$OrdersTableReferences
                                        ._operatorIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (currencyCode) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.currencyCode,
                                    referencedTable: $$OrdersTableReferences._currencyCodeTable(db),
                                    referencedColumn: $$OrdersTableReferences
                                        ._currencyCodeTable(db)
                                        .code,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (orderLineItemsRefs)
                        await $_getPrefetchedData<OrderRow, $OrdersTable, OrderLineItemRow>(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences._orderLineItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(db, table, p0).orderLineItemsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.orderId == item.id),
                          typedResults: items,
                        ),
                      if (paymentLegsRefs)
                        await $_getPrefetchedData<OrderRow, $OrdersTable, PaymentLegRow>(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences._paymentLegsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(db, table, p0).paymentLegsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.orderId == item.id),
                          typedResults: items,
                        ),
                      if (ledgerEntriesRefs)
                        await $_getPrefetchedData<OrderRow, $OrdersTable, LedgerEntryRow>(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences._ledgerEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(db, table, p0).ledgerEntriesRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.orderId == item.id),
                          typedResults: items,
                        ),
                      if (refundRecordsRefs)
                        await $_getPrefetchedData<OrderRow, $OrdersTable, RefundRecordRow>(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences._refundRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(db, table, p0).refundRecordsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.orderId == item.id),
                          typedResults: items,
                        ),
                      if (exceptionEventsRefs)
                        await $_getPrefetchedData<OrderRow, $OrdersTable, ExceptionEventRow>(
                          currentTable: table,
                          referencedTable: $$OrdersTableReferences._exceptionEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$OrdersTableReferences(db, table, p0).exceptionEventsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.orderId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$OrdersTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $OrdersTable,
      OrderRow,
      $$OrdersTableFilterComposer,
      $$OrdersTableOrderingComposer,
      $$OrdersTableAnnotationComposer,
      $$OrdersTableCreateCompanionBuilder,
      $$OrdersTableUpdateCompanionBuilder,
      (OrderRow, $$OrdersTableReferences),
      OrderRow,
      PrefetchHooks Function({
        bool shiftId,
        bool resellerId,
        bool operatorId,
        bool currencyCode,
        bool orderLineItemsRefs,
        bool paymentLegsRefs,
        bool ledgerEntriesRefs,
        bool refundRecordsRefs,
        bool exceptionEventsRefs,
      })
    >;
typedef $$OrderLineItemsTableCreateCompanionBuilder =
    OrderLineItemsCompanion Function({
      required String id,
      required String orderId,
      Value<String?> catalogItemId,
      required String sku,
      required String name,
      required String currencyCode,
      required int unitPriceMinor,
      required int quantity,
      required int lineTotalMinor,
      Value<String?> customNote,
      Value<int> rowid,
    });
typedef $$OrderLineItemsTableUpdateCompanionBuilder =
    OrderLineItemsCompanion Function({
      Value<String> id,
      Value<String> orderId,
      Value<String?> catalogItemId,
      Value<String> sku,
      Value<String> name,
      Value<String> currencyCode,
      Value<int> unitPriceMinor,
      Value<int> quantity,
      Value<int> lineTotalMinor,
      Value<String?> customNote,
      Value<int> rowid,
    });

final class $$OrderLineItemsTableReferences
    extends BaseReferences<_$PosDatabase, $OrderLineItemsTable, OrderLineItemRow> {
  $$OrderLineItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _orderIdTable(_$PosDatabase db) =>
      db.orders.createAlias($_aliasNameGenerator(db.orderLineItems.orderId, db.orders.id));

  $$OrdersTableProcessedTableManager get orderId {
    final $_column = $_itemColumn<String>('order_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_orderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CatalogItemsTable _catalogItemIdTable(_$PosDatabase db) => db.catalogItems.createAlias(
    $_aliasNameGenerator(db.orderLineItems.catalogItemId, db.catalogItems.id),
  );

  $$CatalogItemsTableProcessedTableManager? get catalogItemId {
    final $_column = $_itemColumn<String>('catalog_item_id');
    if ($_column == null) return null;
    final manager = $$CatalogItemsTableTableManager(
      $_db,
      $_db.catalogItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catalogItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.orderLineItems.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$OrderLineItemsTableFilterComposer extends Composer<_$PosDatabase, $OrderLineItemsTable> {
  $$OrderLineItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unitPriceMinor =>
      $composableBuilder(column: $table.unitPriceMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lineTotalMinor =>
      $composableBuilder(column: $table.lineTotalMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customNote =>
      $composableBuilder(column: $table.customNote, builder: (column) => ColumnFilters(column));

  $$OrdersTableFilterComposer get orderId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatalogItemsTableFilterComposer get catalogItemId {
    final $$CatalogItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catalogItemId,
      referencedTable: $db.catalogItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CatalogItemsTableFilterComposer(
            $db: $db,
            $table: $db.catalogItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrderLineItemsTableOrderingComposer extends Composer<_$PosDatabase, $OrderLineItemsTable> {
  $$OrderLineItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unitPriceMinor => $composableBuilder(
    column: $table.unitPriceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lineTotalMinor => $composableBuilder(
    column: $table.lineTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customNote =>
      $composableBuilder(column: $table.customNote, builder: (column) => ColumnOrderings(column));

  $$OrdersTableOrderingComposer get orderId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatalogItemsTableOrderingComposer get catalogItemId {
    final $$CatalogItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catalogItemId,
      referencedTable: $db.catalogItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CatalogItemsTableOrderingComposer(
            $db: $db,
            $table: $db.catalogItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrderLineItemsTableAnnotationComposer
    extends Composer<_$PosDatabase, $OrderLineItemsTable> {
  $$OrderLineItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get unitPriceMinor =>
      $composableBuilder(column: $table.unitPriceMinor, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<int> get lineTotalMinor =>
      $composableBuilder(column: $table.lineTotalMinor, builder: (column) => column);

  GeneratedColumn<String> get customNote =>
      $composableBuilder(column: $table.customNote, builder: (column) => column);

  $$OrdersTableAnnotationComposer get orderId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatalogItemsTableAnnotationComposer get catalogItemId {
    final $$CatalogItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catalogItemId,
      referencedTable: $db.catalogItems,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CatalogItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OrderLineItemsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $OrderLineItemsTable,
          OrderLineItemRow,
          $$OrderLineItemsTableFilterComposer,
          $$OrderLineItemsTableOrderingComposer,
          $$OrderLineItemsTableAnnotationComposer,
          $$OrderLineItemsTableCreateCompanionBuilder,
          $$OrderLineItemsTableUpdateCompanionBuilder,
          (OrderLineItemRow, $$OrderLineItemsTableReferences),
          OrderLineItemRow,
          PrefetchHooks Function({bool orderId, bool catalogItemId, bool currencyCode})
        > {
  $$OrderLineItemsTableTableManager(_$PosDatabase db, $OrderLineItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OrderLineItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OrderLineItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OrderLineItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<String?> catalogItemId = const Value.absent(),
                Value<String> sku = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> unitPriceMinor = const Value.absent(),
                Value<int> quantity = const Value.absent(),
                Value<int> lineTotalMinor = const Value.absent(),
                Value<String?> customNote = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrderLineItemsCompanion(
                id: id,
                orderId: orderId,
                catalogItemId: catalogItemId,
                sku: sku,
                name: name,
                currencyCode: currencyCode,
                unitPriceMinor: unitPriceMinor,
                quantity: quantity,
                lineTotalMinor: lineTotalMinor,
                customNote: customNote,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orderId,
                Value<String?> catalogItemId = const Value.absent(),
                required String sku,
                required String name,
                required String currencyCode,
                required int unitPriceMinor,
                required int quantity,
                required int lineTotalMinor,
                Value<String?> customNote = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OrderLineItemsCompanion.insert(
                id: id,
                orderId: orderId,
                catalogItemId: catalogItemId,
                sku: sku,
                name: name,
                currencyCode: currencyCode,
                unitPriceMinor: unitPriceMinor,
                quantity: quantity,
                lineTotalMinor: lineTotalMinor,
                customNote: customNote,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$OrderLineItemsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({orderId = false, catalogItemId = false, currencyCode = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (orderId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.orderId,
                                referencedTable: $$OrderLineItemsTableReferences._orderIdTable(db),
                                referencedColumn: $$OrderLineItemsTableReferences
                                    ._orderIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (catalogItemId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.catalogItemId,
                                referencedTable: $$OrderLineItemsTableReferences
                                    ._catalogItemIdTable(db),
                                referencedColumn: $$OrderLineItemsTableReferences
                                    ._catalogItemIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (currencyCode) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.currencyCode,
                                referencedTable: $$OrderLineItemsTableReferences._currencyCodeTable(
                                  db,
                                ),
                                referencedColumn: $$OrderLineItemsTableReferences
                                    ._currencyCodeTable(db)
                                    .code,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OrderLineItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $OrderLineItemsTable,
      OrderLineItemRow,
      $$OrderLineItemsTableFilterComposer,
      $$OrderLineItemsTableOrderingComposer,
      $$OrderLineItemsTableAnnotationComposer,
      $$OrderLineItemsTableCreateCompanionBuilder,
      $$OrderLineItemsTableUpdateCompanionBuilder,
      (OrderLineItemRow, $$OrderLineItemsTableReferences),
      OrderLineItemRow,
      PrefetchHooks Function({bool orderId, bool catalogItemId, bool currencyCode})
    >;
typedef $$PaymentLegsTableCreateCompanionBuilder =
    PaymentLegsCompanion Function({
      required String id,
      required String orderId,
      required int legIndex,
      required String idempotencyKey,
      required TenderType tenderType,
      required String currencyCode,
      required int amountMinor,
      Value<int?> cashTenderedMinor,
      Value<int?> cashChangeMinor,
      required PaymentLegState fsmState,
      required int fsmRank,
      Value<int> serverEventSeq,
      Value<String?> edcReference,
      Value<String?> approvalCode,
      Value<String?> maskedPan,
      Value<String?> cardTokenHash,
      Value<String?> gatewayIntentId,
      Value<String?> batchId,
      Value<int> printCount,
      Value<int?> expiresAtMonotonicMs,
      required int createdAtServerMs,
      required int updatedAtServerMs,
      Value<int> rowid,
    });
typedef $$PaymentLegsTableUpdateCompanionBuilder =
    PaymentLegsCompanion Function({
      Value<String> id,
      Value<String> orderId,
      Value<int> legIndex,
      Value<String> idempotencyKey,
      Value<TenderType> tenderType,
      Value<String> currencyCode,
      Value<int> amountMinor,
      Value<int?> cashTenderedMinor,
      Value<int?> cashChangeMinor,
      Value<PaymentLegState> fsmState,
      Value<int> fsmRank,
      Value<int> serverEventSeq,
      Value<String?> edcReference,
      Value<String?> approvalCode,
      Value<String?> maskedPan,
      Value<String?> cardTokenHash,
      Value<String?> gatewayIntentId,
      Value<String?> batchId,
      Value<int> printCount,
      Value<int?> expiresAtMonotonicMs,
      Value<int> createdAtServerMs,
      Value<int> updatedAtServerMs,
      Value<int> rowid,
    });

final class $$PaymentLegsTableReferences
    extends BaseReferences<_$PosDatabase, $PaymentLegsTable, PaymentLegRow> {
  $$PaymentLegsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _orderIdTable(_$PosDatabase db) =>
      db.orders.createAlias($_aliasNameGenerator(db.paymentLegs.orderId, db.orders.id));

  $$OrdersTableProcessedTableManager get orderId {
    final $_column = $_itemColumn<String>('order_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_orderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.paymentLegs.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static MultiTypedResultKey<$LedgerEntriesTable, List<LedgerEntryRow>> _ledgerEntriesRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.ledgerEntries,
    aliasName: $_aliasNameGenerator(db.paymentLegs.id, db.ledgerEntries.paymentLegId),
  );

  $$LedgerEntriesTableProcessedTableManager get ledgerEntriesRefs {
    final manager = $$LedgerEntriesTableTableManager(
      $_db,
      $_db.ledgerEntries,
    ).filter((f) => f.paymentLegId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_ledgerEntriesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$RefundRecordsTable, List<RefundRecordRow>> _refundRecordsRefsTable(
    _$PosDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.refundRecords,
    aliasName: $_aliasNameGenerator(db.paymentLegs.id, db.refundRecords.paymentLegId),
  );

  $$RefundRecordsTableProcessedTableManager get refundRecordsRefs {
    final manager = $$RefundRecordsTableTableManager(
      $_db,
      $_db.refundRecords,
    ).filter((f) => f.paymentLegId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_refundRecordsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$OfflineQueueItemsTable, List<OfflineQueueItemRow>>
  _offlineQueueItemsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.offlineQueueItems,
    aliasName: $_aliasNameGenerator(db.paymentLegs.id, db.offlineQueueItems.paymentLegId),
  );

  $$OfflineQueueItemsTableProcessedTableManager get offlineQueueItemsRefs {
    final manager = $$OfflineQueueItemsTableTableManager(
      $_db,
      $_db.offlineQueueItems,
    ).filter((f) => f.paymentLegId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_offlineQueueItemsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ExceptionEventsTable, List<ExceptionEventRow>>
  _exceptionEventsRefsTable(_$PosDatabase db) => MultiTypedResultKey.fromTable(
    db.exceptionEvents,
    aliasName: $_aliasNameGenerator(db.paymentLegs.id, db.exceptionEvents.paymentLegId),
  );

  $$ExceptionEventsTableProcessedTableManager get exceptionEventsRefs {
    final manager = $$ExceptionEventsTableTableManager(
      $_db,
      $_db.exceptionEvents,
    ).filter((f) => f.paymentLegId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_exceptionEventsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PaymentLegsTableFilterComposer extends Composer<_$PosDatabase, $PaymentLegsTable> {
  $$PaymentLegsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get legIndex =>
      $composableBuilder(column: $table.legIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get idempotencyKey =>
      $composableBuilder(column: $table.idempotencyKey, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<TenderType, TenderType, String> get tenderType =>
      $composableBuilder(
        column: $table.tenderType,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cashTenderedMinor => $composableBuilder(
    column: $table.cashTenderedMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cashChangeMinor => $composableBuilder(
    column: $table.cashChangeMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PaymentLegState, PaymentLegState, String> get fsmState =>
      $composableBuilder(
        column: $table.fsmState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get fsmRank =>
      $composableBuilder(column: $table.fsmRank, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get serverEventSeq =>
      $composableBuilder(column: $table.serverEventSeq, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get edcReference =>
      $composableBuilder(column: $table.edcReference, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get approvalCode =>
      $composableBuilder(column: $table.approvalCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get maskedPan =>
      $composableBuilder(column: $table.maskedPan, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cardTokenHash =>
      $composableBuilder(column: $table.cardTokenHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get gatewayIntentId => $composableBuilder(
    column: $table.gatewayIntentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get printCount =>
      $composableBuilder(column: $table.printCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get expiresAtMonotonicMs => $composableBuilder(
    column: $table.expiresAtMonotonicMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtServerMs => $composableBuilder(
    column: $table.updatedAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get orderId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> ledgerEntriesRefs(
    Expression<bool> Function($$LedgerEntriesTableFilterComposer f) f,
  ) {
    final $$LedgerEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerEntriesTableFilterComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> refundRecordsRefs(
    Expression<bool> Function($$RefundRecordsTableFilterComposer f) f,
  ) {
    final $$RefundRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableFilterComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> offlineQueueItemsRefs(
    Expression<bool> Function($$OfflineQueueItemsTableFilterComposer f) f,
  ) {
    final $$OfflineQueueItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.offlineQueueItems,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OfflineQueueItemsTableFilterComposer(
            $db: $db,
            $table: $db.offlineQueueItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> exceptionEventsRefs(
    Expression<bool> Function($$ExceptionEventsTableFilterComposer f) f,
  ) {
    final $$ExceptionEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exceptionEvents,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExceptionEventsTableFilterComposer(
            $db: $db,
            $table: $db.exceptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PaymentLegsTableOrderingComposer extends Composer<_$PosDatabase, $PaymentLegsTable> {
  $$PaymentLegsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get legIndex =>
      $composableBuilder(column: $table.legIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenderType =>
      $composableBuilder(column: $table.tenderType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cashTenderedMinor => $composableBuilder(
    column: $table.cashTenderedMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cashChangeMinor => $composableBuilder(
    column: $table.cashChangeMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fsmState =>
      $composableBuilder(column: $table.fsmState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fsmRank =>
      $composableBuilder(column: $table.fsmRank, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get serverEventSeq => $composableBuilder(
    column: $table.serverEventSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get edcReference =>
      $composableBuilder(column: $table.edcReference, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get approvalCode =>
      $composableBuilder(column: $table.approvalCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get maskedPan =>
      $composableBuilder(column: $table.maskedPan, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cardTokenHash => $composableBuilder(
    column: $table.cardTokenHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gatewayIntentId => $composableBuilder(
    column: $table.gatewayIntentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get printCount =>
      $composableBuilder(column: $table.printCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get expiresAtMonotonicMs => $composableBuilder(
    column: $table.expiresAtMonotonicMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtServerMs => $composableBuilder(
    column: $table.updatedAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get orderId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PaymentLegsTableAnnotationComposer extends Composer<_$PosDatabase, $PaymentLegsTable> {
  $$PaymentLegsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get legIndex =>
      $composableBuilder(column: $table.legIndex, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey =>
      $composableBuilder(column: $table.idempotencyKey, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TenderType, String> get tenderType =>
      $composableBuilder(column: $table.tenderType, builder: (column) => column);

  GeneratedColumn<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => column);

  GeneratedColumn<int> get cashTenderedMinor =>
      $composableBuilder(column: $table.cashTenderedMinor, builder: (column) => column);

  GeneratedColumn<int> get cashChangeMinor =>
      $composableBuilder(column: $table.cashChangeMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PaymentLegState, String> get fsmState =>
      $composableBuilder(column: $table.fsmState, builder: (column) => column);

  GeneratedColumn<int> get fsmRank =>
      $composableBuilder(column: $table.fsmRank, builder: (column) => column);

  GeneratedColumn<int> get serverEventSeq =>
      $composableBuilder(column: $table.serverEventSeq, builder: (column) => column);

  GeneratedColumn<String> get edcReference =>
      $composableBuilder(column: $table.edcReference, builder: (column) => column);

  GeneratedColumn<String> get approvalCode =>
      $composableBuilder(column: $table.approvalCode, builder: (column) => column);

  GeneratedColumn<String> get maskedPan =>
      $composableBuilder(column: $table.maskedPan, builder: (column) => column);

  GeneratedColumn<String> get cardTokenHash =>
      $composableBuilder(column: $table.cardTokenHash, builder: (column) => column);

  GeneratedColumn<String> get gatewayIntentId =>
      $composableBuilder(column: $table.gatewayIntentId, builder: (column) => column);

  GeneratedColumn<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<int> get printCount =>
      $composableBuilder(column: $table.printCount, builder: (column) => column);

  GeneratedColumn<int> get expiresAtMonotonicMs =>
      $composableBuilder(column: $table.expiresAtMonotonicMs, builder: (column) => column);

  GeneratedColumn<int> get createdAtServerMs =>
      $composableBuilder(column: $table.createdAtServerMs, builder: (column) => column);

  GeneratedColumn<int> get updatedAtServerMs =>
      $composableBuilder(column: $table.updatedAtServerMs, builder: (column) => column);

  $$OrdersTableAnnotationComposer get orderId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> ledgerEntriesRefs<T extends Object>(
    Expression<T> Function($$LedgerEntriesTableAnnotationComposer a) f,
  ) {
    final $$LedgerEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ledgerEntries,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$LedgerEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.ledgerEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> refundRecordsRefs<T extends Object>(
    Expression<T> Function($$RefundRecordsTableAnnotationComposer a) f,
  ) {
    final $$RefundRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.refundRecords,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$RefundRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.refundRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> offlineQueueItemsRefs<T extends Object>(
    Expression<T> Function($$OfflineQueueItemsTableAnnotationComposer a) f,
  ) {
    final $$OfflineQueueItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.offlineQueueItems,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OfflineQueueItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.offlineQueueItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> exceptionEventsRefs<T extends Object>(
    Expression<T> Function($$ExceptionEventsTableAnnotationComposer a) f,
  ) {
    final $$ExceptionEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.exceptionEvents,
      getReferencedColumn: (t) => t.paymentLegId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ExceptionEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.exceptionEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PaymentLegsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $PaymentLegsTable,
          PaymentLegRow,
          $$PaymentLegsTableFilterComposer,
          $$PaymentLegsTableOrderingComposer,
          $$PaymentLegsTableAnnotationComposer,
          $$PaymentLegsTableCreateCompanionBuilder,
          $$PaymentLegsTableUpdateCompanionBuilder,
          (PaymentLegRow, $$PaymentLegsTableReferences),
          PaymentLegRow,
          PrefetchHooks Function({
            bool orderId,
            bool currencyCode,
            bool ledgerEntriesRefs,
            bool refundRecordsRefs,
            bool offlineQueueItemsRefs,
            bool exceptionEventsRefs,
          })
        > {
  $$PaymentLegsTableTableManager(_$PosDatabase db, $PaymentLegsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PaymentLegsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PaymentLegsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PaymentLegsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<int> legIndex = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<TenderType> tenderType = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int?> cashTenderedMinor = const Value.absent(),
                Value<int?> cashChangeMinor = const Value.absent(),
                Value<PaymentLegState> fsmState = const Value.absent(),
                Value<int> fsmRank = const Value.absent(),
                Value<int> serverEventSeq = const Value.absent(),
                Value<String?> edcReference = const Value.absent(),
                Value<String?> approvalCode = const Value.absent(),
                Value<String?> maskedPan = const Value.absent(),
                Value<String?> cardTokenHash = const Value.absent(),
                Value<String?> gatewayIntentId = const Value.absent(),
                Value<String?> batchId = const Value.absent(),
                Value<int> printCount = const Value.absent(),
                Value<int?> expiresAtMonotonicMs = const Value.absent(),
                Value<int> createdAtServerMs = const Value.absent(),
                Value<int> updatedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PaymentLegsCompanion(
                id: id,
                orderId: orderId,
                legIndex: legIndex,
                idempotencyKey: idempotencyKey,
                tenderType: tenderType,
                currencyCode: currencyCode,
                amountMinor: amountMinor,
                cashTenderedMinor: cashTenderedMinor,
                cashChangeMinor: cashChangeMinor,
                fsmState: fsmState,
                fsmRank: fsmRank,
                serverEventSeq: serverEventSeq,
                edcReference: edcReference,
                approvalCode: approvalCode,
                maskedPan: maskedPan,
                cardTokenHash: cardTokenHash,
                gatewayIntentId: gatewayIntentId,
                batchId: batchId,
                printCount: printCount,
                expiresAtMonotonicMs: expiresAtMonotonicMs,
                createdAtServerMs: createdAtServerMs,
                updatedAtServerMs: updatedAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orderId,
                required int legIndex,
                required String idempotencyKey,
                required TenderType tenderType,
                required String currencyCode,
                required int amountMinor,
                Value<int?> cashTenderedMinor = const Value.absent(),
                Value<int?> cashChangeMinor = const Value.absent(),
                required PaymentLegState fsmState,
                required int fsmRank,
                Value<int> serverEventSeq = const Value.absent(),
                Value<String?> edcReference = const Value.absent(),
                Value<String?> approvalCode = const Value.absent(),
                Value<String?> maskedPan = const Value.absent(),
                Value<String?> cardTokenHash = const Value.absent(),
                Value<String?> gatewayIntentId = const Value.absent(),
                Value<String?> batchId = const Value.absent(),
                Value<int> printCount = const Value.absent(),
                Value<int?> expiresAtMonotonicMs = const Value.absent(),
                required int createdAtServerMs,
                required int updatedAtServerMs,
                Value<int> rowid = const Value.absent(),
              }) => PaymentLegsCompanion.insert(
                id: id,
                orderId: orderId,
                legIndex: legIndex,
                idempotencyKey: idempotencyKey,
                tenderType: tenderType,
                currencyCode: currencyCode,
                amountMinor: amountMinor,
                cashTenderedMinor: cashTenderedMinor,
                cashChangeMinor: cashChangeMinor,
                fsmState: fsmState,
                fsmRank: fsmRank,
                serverEventSeq: serverEventSeq,
                edcReference: edcReference,
                approvalCode: approvalCode,
                maskedPan: maskedPan,
                cardTokenHash: cardTokenHash,
                gatewayIntentId: gatewayIntentId,
                batchId: batchId,
                printCount: printCount,
                expiresAtMonotonicMs: expiresAtMonotonicMs,
                createdAtServerMs: createdAtServerMs,
                updatedAtServerMs: updatedAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$PaymentLegsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                orderId = false,
                currencyCode = false,
                ledgerEntriesRefs = false,
                refundRecordsRefs = false,
                offlineQueueItemsRefs = false,
                exceptionEventsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (ledgerEntriesRefs) db.ledgerEntries,
                    if (refundRecordsRefs) db.refundRecords,
                    if (offlineQueueItemsRefs) db.offlineQueueItems,
                    if (exceptionEventsRefs) db.exceptionEvents,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (orderId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.orderId,
                                    referencedTable: $$PaymentLegsTableReferences._orderIdTable(db),
                                    referencedColumn: $$PaymentLegsTableReferences
                                        ._orderIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (currencyCode) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.currencyCode,
                                    referencedTable: $$PaymentLegsTableReferences
                                        ._currencyCodeTable(db),
                                    referencedColumn: $$PaymentLegsTableReferences
                                        ._currencyCodeTable(db)
                                        .code,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (ledgerEntriesRefs)
                        await $_getPrefetchedData<PaymentLegRow, $PaymentLegsTable, LedgerEntryRow>(
                          currentTable: table,
                          referencedTable: $$PaymentLegsTableReferences._ledgerEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaymentLegsTableReferences(db, table, p0).ledgerEntriesRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.paymentLegId == item.id),
                          typedResults: items,
                        ),
                      if (refundRecordsRefs)
                        await $_getPrefetchedData<
                          PaymentLegRow,
                          $PaymentLegsTable,
                          RefundRecordRow
                        >(
                          currentTable: table,
                          referencedTable: $$PaymentLegsTableReferences._refundRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PaymentLegsTableReferences(db, table, p0).refundRecordsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.paymentLegId == item.id),
                          typedResults: items,
                        ),
                      if (offlineQueueItemsRefs)
                        await $_getPrefetchedData<
                          PaymentLegRow,
                          $PaymentLegsTable,
                          OfflineQueueItemRow
                        >(
                          currentTable: table,
                          referencedTable: $$PaymentLegsTableReferences._offlineQueueItemsRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $$PaymentLegsTableReferences(db, table, p0).offlineQueueItemsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.paymentLegId == item.id),
                          typedResults: items,
                        ),
                      if (exceptionEventsRefs)
                        await $_getPrefetchedData<
                          PaymentLegRow,
                          $PaymentLegsTable,
                          ExceptionEventRow
                        >(
                          currentTable: table,
                          referencedTable: $$PaymentLegsTableReferences._exceptionEventsRefsTable(
                            db,
                          ),
                          managerFromTypedResult: (p0) =>
                              $$PaymentLegsTableReferences(db, table, p0).exceptionEventsRefs,
                          referencedItemsForCurrentItem: (item, referencedItems) =>
                              referencedItems.where((e) => e.paymentLegId == item.id),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PaymentLegsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $PaymentLegsTable,
      PaymentLegRow,
      $$PaymentLegsTableFilterComposer,
      $$PaymentLegsTableOrderingComposer,
      $$PaymentLegsTableAnnotationComposer,
      $$PaymentLegsTableCreateCompanionBuilder,
      $$PaymentLegsTableUpdateCompanionBuilder,
      (PaymentLegRow, $$PaymentLegsTableReferences),
      PaymentLegRow,
      PrefetchHooks Function({
        bool orderId,
        bool currencyCode,
        bool ledgerEntriesRefs,
        bool refundRecordsRefs,
        bool offlineQueueItemsRefs,
        bool exceptionEventsRefs,
      })
    >;
typedef $$LedgerEntriesTableCreateCompanionBuilder =
    LedgerEntriesCompanion Function({
      required String id,
      required String journalBatchId,
      required String orderId,
      Value<String?> paymentLegId,
      required AccountCode accountCode,
      required String currencyCode,
      required int debitMinor,
      required int creditMinor,
      required LedgerEntryType entryType,
      required String entryHash,
      required int createdAtServerMs,
      Value<int> rowid,
    });
typedef $$LedgerEntriesTableUpdateCompanionBuilder =
    LedgerEntriesCompanion Function({
      Value<String> id,
      Value<String> journalBatchId,
      Value<String> orderId,
      Value<String?> paymentLegId,
      Value<AccountCode> accountCode,
      Value<String> currencyCode,
      Value<int> debitMinor,
      Value<int> creditMinor,
      Value<LedgerEntryType> entryType,
      Value<String> entryHash,
      Value<int> createdAtServerMs,
      Value<int> rowid,
    });

final class $$LedgerEntriesTableReferences
    extends BaseReferences<_$PosDatabase, $LedgerEntriesTable, LedgerEntryRow> {
  $$LedgerEntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _orderIdTable(_$PosDatabase db) =>
      db.orders.createAlias($_aliasNameGenerator(db.ledgerEntries.orderId, db.orders.id));

  $$OrdersTableProcessedTableManager get orderId {
    final $_column = $_itemColumn<String>('order_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_orderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PaymentLegsTable _paymentLegIdTable(_$PosDatabase db) => db.paymentLegs.createAlias(
    $_aliasNameGenerator(db.ledgerEntries.paymentLegId, db.paymentLegs.id),
  );

  $$PaymentLegsTableProcessedTableManager? get paymentLegId {
    final $_column = $_itemColumn<String>('payment_leg_id');
    if ($_column == null) return null;
    final manager = $$PaymentLegsTableTableManager(
      $_db,
      $_db.paymentLegs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paymentLegIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.ledgerEntries.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LedgerEntriesTableFilterComposer extends Composer<_$PosDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get journalBatchId =>
      $composableBuilder(column: $table.journalBatchId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<AccountCode, AccountCode, String> get accountCode =>
      $composableBuilder(
        column: $table.accountCode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get debitMinor =>
      $composableBuilder(column: $table.debitMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get creditMinor =>
      $composableBuilder(column: $table.creditMinor, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<LedgerEntryType, LedgerEntryType, String> get entryType =>
      $composableBuilder(
        column: $table.entryType,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get entryHash =>
      $composableBuilder(column: $table.entryHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get orderId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableFilterComposer get paymentLegId {
    final $$PaymentLegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableFilterComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerEntriesTableOrderingComposer extends Composer<_$PosDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get journalBatchId => $composableBuilder(
    column: $table.journalBatchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get accountCode =>
      $composableBuilder(column: $table.accountCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get debitMinor =>
      $composableBuilder(column: $table.debitMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get creditMinor =>
      $composableBuilder(column: $table.creditMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entryType =>
      $composableBuilder(column: $table.entryType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entryHash =>
      $composableBuilder(column: $table.entryHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get orderId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableOrderingComposer get paymentLegId {
    final $$PaymentLegsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableOrderingComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerEntriesTableAnnotationComposer extends Composer<_$PosDatabase, $LedgerEntriesTable> {
  $$LedgerEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get journalBatchId =>
      $composableBuilder(column: $table.journalBatchId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AccountCode, String> get accountCode =>
      $composableBuilder(column: $table.accountCode, builder: (column) => column);

  GeneratedColumn<int> get debitMinor =>
      $composableBuilder(column: $table.debitMinor, builder: (column) => column);

  GeneratedColumn<int> get creditMinor =>
      $composableBuilder(column: $table.creditMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LedgerEntryType, String> get entryType =>
      $composableBuilder(column: $table.entryType, builder: (column) => column);

  GeneratedColumn<String> get entryHash =>
      $composableBuilder(column: $table.entryHash, builder: (column) => column);

  GeneratedColumn<int> get createdAtServerMs =>
      $composableBuilder(column: $table.createdAtServerMs, builder: (column) => column);

  $$OrdersTableAnnotationComposer get orderId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableAnnotationComposer get paymentLegId {
    final $$PaymentLegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LedgerEntriesTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $LedgerEntriesTable,
          LedgerEntryRow,
          $$LedgerEntriesTableFilterComposer,
          $$LedgerEntriesTableOrderingComposer,
          $$LedgerEntriesTableAnnotationComposer,
          $$LedgerEntriesTableCreateCompanionBuilder,
          $$LedgerEntriesTableUpdateCompanionBuilder,
          (LedgerEntryRow, $$LedgerEntriesTableReferences),
          LedgerEntryRow,
          PrefetchHooks Function({bool orderId, bool paymentLegId, bool currencyCode})
        > {
  $$LedgerEntriesTableTableManager(_$PosDatabase db, $LedgerEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$LedgerEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LedgerEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LedgerEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> journalBatchId = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<String?> paymentLegId = const Value.absent(),
                Value<AccountCode> accountCode = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> debitMinor = const Value.absent(),
                Value<int> creditMinor = const Value.absent(),
                Value<LedgerEntryType> entryType = const Value.absent(),
                Value<String> entryHash = const Value.absent(),
                Value<int> createdAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LedgerEntriesCompanion(
                id: id,
                journalBatchId: journalBatchId,
                orderId: orderId,
                paymentLegId: paymentLegId,
                accountCode: accountCode,
                currencyCode: currencyCode,
                debitMinor: debitMinor,
                creditMinor: creditMinor,
                entryType: entryType,
                entryHash: entryHash,
                createdAtServerMs: createdAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String journalBatchId,
                required String orderId,
                Value<String?> paymentLegId = const Value.absent(),
                required AccountCode accountCode,
                required String currencyCode,
                required int debitMinor,
                required int creditMinor,
                required LedgerEntryType entryType,
                required String entryHash,
                required int createdAtServerMs,
                Value<int> rowid = const Value.absent(),
              }) => LedgerEntriesCompanion.insert(
                id: id,
                journalBatchId: journalBatchId,
                orderId: orderId,
                paymentLegId: paymentLegId,
                accountCode: accountCode,
                currencyCode: currencyCode,
                debitMinor: debitMinor,
                creditMinor: creditMinor,
                entryType: entryType,
                entryHash: entryHash,
                createdAtServerMs: createdAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$LedgerEntriesTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({orderId = false, paymentLegId = false, currencyCode = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (orderId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.orderId,
                                referencedTable: $$LedgerEntriesTableReferences._orderIdTable(db),
                                referencedColumn: $$LedgerEntriesTableReferences
                                    ._orderIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (paymentLegId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.paymentLegId,
                                referencedTable: $$LedgerEntriesTableReferences._paymentLegIdTable(
                                  db,
                                ),
                                referencedColumn: $$LedgerEntriesTableReferences
                                    ._paymentLegIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (currencyCode) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.currencyCode,
                                referencedTable: $$LedgerEntriesTableReferences._currencyCodeTable(
                                  db,
                                ),
                                referencedColumn: $$LedgerEntriesTableReferences
                                    ._currencyCodeTable(db)
                                    .code,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LedgerEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $LedgerEntriesTable,
      LedgerEntryRow,
      $$LedgerEntriesTableFilterComposer,
      $$LedgerEntriesTableOrderingComposer,
      $$LedgerEntriesTableAnnotationComposer,
      $$LedgerEntriesTableCreateCompanionBuilder,
      $$LedgerEntriesTableUpdateCompanionBuilder,
      (LedgerEntryRow, $$LedgerEntriesTableReferences),
      LedgerEntryRow,
      PrefetchHooks Function({bool orderId, bool paymentLegId, bool currencyCode})
    >;
typedef $$RefundRecordsTableCreateCompanionBuilder =
    RefundRecordsCompanion Function({
      required String id,
      required String orderId,
      Value<String?> paymentLegId,
      required String idempotencyKey,
      required String currencyCode,
      required int amountMinor,
      required StructuredReasonCode reasonCode,
      required String authorizedBySupervisorId,
      Value<String?> gatewayRefundRef,
      required int createdAtServerMs,
      Value<int> rowid,
    });
typedef $$RefundRecordsTableUpdateCompanionBuilder =
    RefundRecordsCompanion Function({
      Value<String> id,
      Value<String> orderId,
      Value<String?> paymentLegId,
      Value<String> idempotencyKey,
      Value<String> currencyCode,
      Value<int> amountMinor,
      Value<StructuredReasonCode> reasonCode,
      Value<String> authorizedBySupervisorId,
      Value<String?> gatewayRefundRef,
      Value<int> createdAtServerMs,
      Value<int> rowid,
    });

final class $$RefundRecordsTableReferences
    extends BaseReferences<_$PosDatabase, $RefundRecordsTable, RefundRecordRow> {
  $$RefundRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _orderIdTable(_$PosDatabase db) =>
      db.orders.createAlias($_aliasNameGenerator(db.refundRecords.orderId, db.orders.id));

  $$OrdersTableProcessedTableManager get orderId {
    final $_column = $_itemColumn<String>('order_id')!;

    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_orderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PaymentLegsTable _paymentLegIdTable(_$PosDatabase db) => db.paymentLegs.createAlias(
    $_aliasNameGenerator(db.refundRecords.paymentLegId, db.paymentLegs.id),
  );

  $$PaymentLegsTableProcessedTableManager? get paymentLegId {
    final $_column = $_itemColumn<String>('payment_leg_id');
    if ($_column == null) return null;
    final manager = $$PaymentLegsTableTableManager(
      $_db,
      $_db.paymentLegs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paymentLegIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.refundRecords.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $OperatorsTable _authorizedBySupervisorIdTable(_$PosDatabase db) =>
      db.operators.createAlias(
        $_aliasNameGenerator(db.refundRecords.authorizedBySupervisorId, db.operators.id),
      );

  $$OperatorsTableProcessedTableManager get authorizedBySupervisorId {
    final $_column = $_itemColumn<String>('authorized_by_supervisor_id')!;

    final manager = $$OperatorsTableTableManager(
      $_db,
      $_db.operators,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_authorizedBySupervisorIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$RefundRecordsTableFilterComposer extends Composer<_$PosDatabase, $RefundRecordsTable> {
  $$RefundRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get idempotencyKey =>
      $composableBuilder(column: $table.idempotencyKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<StructuredReasonCode, StructuredReasonCode, String>
  get reasonCode => $composableBuilder(
    column: $table.reasonCode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get gatewayRefundRef => $composableBuilder(
    column: $table.gatewayRefundRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get orderId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableFilterComposer get paymentLegId {
    final $$PaymentLegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableFilterComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableFilterComposer get authorizedBySupervisorId {
    final $$OperatorsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.authorizedBySupervisorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableFilterComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RefundRecordsTableOrderingComposer extends Composer<_$PosDatabase, $RefundRecordsTable> {
  $$RefundRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reasonCode =>
      $composableBuilder(column: $table.reasonCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gatewayRefundRef => $composableBuilder(
    column: $table.gatewayRefundRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get orderId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableOrderingComposer get paymentLegId {
    final $$PaymentLegsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableOrderingComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableOrderingComposer get authorizedBySupervisorId {
    final $$OperatorsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.authorizedBySupervisorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableOrderingComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RefundRecordsTableAnnotationComposer extends Composer<_$PosDatabase, $RefundRecordsTable> {
  $$RefundRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey =>
      $composableBuilder(column: $table.idempotencyKey, builder: (column) => column);

  GeneratedColumn<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<StructuredReasonCode, String> get reasonCode =>
      $composableBuilder(column: $table.reasonCode, builder: (column) => column);

  GeneratedColumn<String> get gatewayRefundRef =>
      $composableBuilder(column: $table.gatewayRefundRef, builder: (column) => column);

  GeneratedColumn<int> get createdAtServerMs =>
      $composableBuilder(column: $table.createdAtServerMs, builder: (column) => column);

  $$OrdersTableAnnotationComposer get orderId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableAnnotationComposer get paymentLegId {
    final $$PaymentLegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$OperatorsTableAnnotationComposer get authorizedBySupervisorId {
    final $$OperatorsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.authorizedBySupervisorId,
      referencedTable: $db.operators,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OperatorsTableAnnotationComposer(
            $db: $db,
            $table: $db.operators,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RefundRecordsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $RefundRecordsTable,
          RefundRecordRow,
          $$RefundRecordsTableFilterComposer,
          $$RefundRecordsTableOrderingComposer,
          $$RefundRecordsTableAnnotationComposer,
          $$RefundRecordsTableCreateCompanionBuilder,
          $$RefundRecordsTableUpdateCompanionBuilder,
          (RefundRecordRow, $$RefundRecordsTableReferences),
          RefundRecordRow,
          PrefetchHooks Function({
            bool orderId,
            bool paymentLegId,
            bool currencyCode,
            bool authorizedBySupervisorId,
          })
        > {
  $$RefundRecordsTableTableManager(_$PosDatabase db, $RefundRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RefundRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RefundRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RefundRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<String?> paymentLegId = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<StructuredReasonCode> reasonCode = const Value.absent(),
                Value<String> authorizedBySupervisorId = const Value.absent(),
                Value<String?> gatewayRefundRef = const Value.absent(),
                Value<int> createdAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RefundRecordsCompanion(
                id: id,
                orderId: orderId,
                paymentLegId: paymentLegId,
                idempotencyKey: idempotencyKey,
                currencyCode: currencyCode,
                amountMinor: amountMinor,
                reasonCode: reasonCode,
                authorizedBySupervisorId: authorizedBySupervisorId,
                gatewayRefundRef: gatewayRefundRef,
                createdAtServerMs: createdAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String orderId,
                Value<String?> paymentLegId = const Value.absent(),
                required String idempotencyKey,
                required String currencyCode,
                required int amountMinor,
                required StructuredReasonCode reasonCode,
                required String authorizedBySupervisorId,
                Value<String?> gatewayRefundRef = const Value.absent(),
                required int createdAtServerMs,
                Value<int> rowid = const Value.absent(),
              }) => RefundRecordsCompanion.insert(
                id: id,
                orderId: orderId,
                paymentLegId: paymentLegId,
                idempotencyKey: idempotencyKey,
                currencyCode: currencyCode,
                amountMinor: amountMinor,
                reasonCode: reasonCode,
                authorizedBySupervisorId: authorizedBySupervisorId,
                gatewayRefundRef: gatewayRefundRef,
                createdAtServerMs: createdAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$RefundRecordsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback:
              ({
                orderId = false,
                paymentLegId = false,
                currencyCode = false,
                authorizedBySupervisorId = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (orderId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.orderId,
                                    referencedTable: $$RefundRecordsTableReferences._orderIdTable(
                                      db,
                                    ),
                                    referencedColumn: $$RefundRecordsTableReferences
                                        ._orderIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (paymentLegId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.paymentLegId,
                                    referencedTable: $$RefundRecordsTableReferences
                                        ._paymentLegIdTable(db),
                                    referencedColumn: $$RefundRecordsTableReferences
                                        ._paymentLegIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (currencyCode) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.currencyCode,
                                    referencedTable: $$RefundRecordsTableReferences
                                        ._currencyCodeTable(db),
                                    referencedColumn: $$RefundRecordsTableReferences
                                        ._currencyCodeTable(db)
                                        .code,
                                  )
                                  as T;
                        }
                        if (authorizedBySupervisorId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.authorizedBySupervisorId,
                                    referencedTable: $$RefundRecordsTableReferences
                                        ._authorizedBySupervisorIdTable(db),
                                    referencedColumn: $$RefundRecordsTableReferences
                                        ._authorizedBySupervisorIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$RefundRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $RefundRecordsTable,
      RefundRecordRow,
      $$RefundRecordsTableFilterComposer,
      $$RefundRecordsTableOrderingComposer,
      $$RefundRecordsTableAnnotationComposer,
      $$RefundRecordsTableCreateCompanionBuilder,
      $$RefundRecordsTableUpdateCompanionBuilder,
      (RefundRecordRow, $$RefundRecordsTableReferences),
      RefundRecordRow,
      PrefetchHooks Function({
        bool orderId,
        bool paymentLegId,
        bool currencyCode,
        bool authorizedBySupervisorId,
      })
    >;
typedef $$OfflineQueueItemsTableCreateCompanionBuilder =
    OfflineQueueItemsCompanion Function({
      required String id,
      required String paymentLegId,
      required String payloadJson,
      Value<String?> maskedCardHash,
      required int queuedAtMonotonicMs,
      required int ttlMs,
      Value<int> retryCount,
      required OfflineReplayStatus replayStatus,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$OfflineQueueItemsTableUpdateCompanionBuilder =
    OfflineQueueItemsCompanion Function({
      Value<String> id,
      Value<String> paymentLegId,
      Value<String> payloadJson,
      Value<String?> maskedCardHash,
      Value<int> queuedAtMonotonicMs,
      Value<int> ttlMs,
      Value<int> retryCount,
      Value<OfflineReplayStatus> replayStatus,
      Value<String?> lastError,
      Value<int> rowid,
    });

final class $$OfflineQueueItemsTableReferences
    extends BaseReferences<_$PosDatabase, $OfflineQueueItemsTable, OfflineQueueItemRow> {
  $$OfflineQueueItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PaymentLegsTable _paymentLegIdTable(_$PosDatabase db) => db.paymentLegs.createAlias(
    $_aliasNameGenerator(db.offlineQueueItems.paymentLegId, db.paymentLegs.id),
  );

  $$PaymentLegsTableProcessedTableManager get paymentLegId {
    final $_column = $_itemColumn<String>('payment_leg_id')!;

    final manager = $$PaymentLegsTableTableManager(
      $_db,
      $_db.paymentLegs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paymentLegIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$OfflineQueueItemsTableFilterComposer
    extends Composer<_$PosDatabase, $OfflineQueueItemsTable> {
  $$OfflineQueueItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson =>
      $composableBuilder(column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get maskedCardHash =>
      $composableBuilder(column: $table.maskedCardHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get queuedAtMonotonicMs => $composableBuilder(
    column: $table.queuedAtMonotonicMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ttlMs =>
      $composableBuilder(column: $table.ttlMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get retryCount =>
      $composableBuilder(column: $table.retryCount, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<OfflineReplayStatus, OfflineReplayStatus, String>
  get replayStatus => $composableBuilder(
    column: $table.replayStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => ColumnFilters(column));

  $$PaymentLegsTableFilterComposer get paymentLegId {
    final $$PaymentLegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableFilterComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OfflineQueueItemsTableOrderingComposer
    extends Composer<_$PosDatabase, $OfflineQueueItemsTable> {
  $$OfflineQueueItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson =>
      $composableBuilder(column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get maskedCardHash => $composableBuilder(
    column: $table.maskedCardHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get queuedAtMonotonicMs => $composableBuilder(
    column: $table.queuedAtMonotonicMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ttlMs =>
      $composableBuilder(column: $table.ttlMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get retryCount =>
      $composableBuilder(column: $table.retryCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get replayStatus =>
      $composableBuilder(column: $table.replayStatus, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => ColumnOrderings(column));

  $$PaymentLegsTableOrderingComposer get paymentLegId {
    final $$PaymentLegsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableOrderingComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OfflineQueueItemsTableAnnotationComposer
    extends Composer<_$PosDatabase, $OfflineQueueItemsTable> {
  $$OfflineQueueItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payloadJson =>
      $composableBuilder(column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<String> get maskedCardHash =>
      $composableBuilder(column: $table.maskedCardHash, builder: (column) => column);

  GeneratedColumn<int> get queuedAtMonotonicMs =>
      $composableBuilder(column: $table.queuedAtMonotonicMs, builder: (column) => column);

  GeneratedColumn<int> get ttlMs =>
      $composableBuilder(column: $table.ttlMs, builder: (column) => column);

  GeneratedColumn<int> get retryCount =>
      $composableBuilder(column: $table.retryCount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<OfflineReplayStatus, String> get replayStatus =>
      $composableBuilder(column: $table.replayStatus, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  $$PaymentLegsTableAnnotationComposer get paymentLegId {
    final $$PaymentLegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OfflineQueueItemsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $OfflineQueueItemsTable,
          OfflineQueueItemRow,
          $$OfflineQueueItemsTableFilterComposer,
          $$OfflineQueueItemsTableOrderingComposer,
          $$OfflineQueueItemsTableAnnotationComposer,
          $$OfflineQueueItemsTableCreateCompanionBuilder,
          $$OfflineQueueItemsTableUpdateCompanionBuilder,
          (OfflineQueueItemRow, $$OfflineQueueItemsTableReferences),
          OfflineQueueItemRow,
          PrefetchHooks Function({bool paymentLegId})
        > {
  $$OfflineQueueItemsTableTableManager(_$PosDatabase db, $OfflineQueueItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OfflineQueueItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OfflineQueueItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OfflineQueueItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> paymentLegId = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String?> maskedCardHash = const Value.absent(),
                Value<int> queuedAtMonotonicMs = const Value.absent(),
                Value<int> ttlMs = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<OfflineReplayStatus> replayStatus = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineQueueItemsCompanion(
                id: id,
                paymentLegId: paymentLegId,
                payloadJson: payloadJson,
                maskedCardHash: maskedCardHash,
                queuedAtMonotonicMs: queuedAtMonotonicMs,
                ttlMs: ttlMs,
                retryCount: retryCount,
                replayStatus: replayStatus,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String paymentLegId,
                required String payloadJson,
                Value<String?> maskedCardHash = const Value.absent(),
                required int queuedAtMonotonicMs,
                required int ttlMs,
                Value<int> retryCount = const Value.absent(),
                required OfflineReplayStatus replayStatus,
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OfflineQueueItemsCompanion.insert(
                id: id,
                paymentLegId: paymentLegId,
                payloadJson: payloadJson,
                maskedCardHash: maskedCardHash,
                queuedAtMonotonicMs: queuedAtMonotonicMs,
                ttlMs: ttlMs,
                retryCount: retryCount,
                replayStatus: replayStatus,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$OfflineQueueItemsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({paymentLegId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (paymentLegId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.paymentLegId,
                                referencedTable: $$OfflineQueueItemsTableReferences
                                    ._paymentLegIdTable(db),
                                referencedColumn: $$OfflineQueueItemsTableReferences
                                    ._paymentLegIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$OfflineQueueItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $OfflineQueueItemsTable,
      OfflineQueueItemRow,
      $$OfflineQueueItemsTableFilterComposer,
      $$OfflineQueueItemsTableOrderingComposer,
      $$OfflineQueueItemsTableAnnotationComposer,
      $$OfflineQueueItemsTableCreateCompanionBuilder,
      $$OfflineQueueItemsTableUpdateCompanionBuilder,
      (OfflineQueueItemRow, $$OfflineQueueItemsTableReferences),
      OfflineQueueItemRow,
      PrefetchHooks Function({bool paymentLegId})
    >;
typedef $$ExceptionEventsTableCreateCompanionBuilder =
    ExceptionEventsCompanion Function({
      required String id,
      required ExceptionType type,
      Value<String?> orderId,
      Value<String?> paymentLegId,
      required String gatewayRef,
      required String currencyCode,
      required int amountMinor,
      Value<int?> latencyDeltaMs,
      required ExceptionStatus status,
      Value<StructuredReasonCode?> reasonCode,
      Value<String?> resolvedBySupervisorId,
      required int createdAtServerMs,
      Value<int?> resolvedAtServerMs,
      Value<int> rowid,
    });
typedef $$ExceptionEventsTableUpdateCompanionBuilder =
    ExceptionEventsCompanion Function({
      Value<String> id,
      Value<ExceptionType> type,
      Value<String?> orderId,
      Value<String?> paymentLegId,
      Value<String> gatewayRef,
      Value<String> currencyCode,
      Value<int> amountMinor,
      Value<int?> latencyDeltaMs,
      Value<ExceptionStatus> status,
      Value<StructuredReasonCode?> reasonCode,
      Value<String?> resolvedBySupervisorId,
      Value<int> createdAtServerMs,
      Value<int?> resolvedAtServerMs,
      Value<int> rowid,
    });

final class $$ExceptionEventsTableReferences
    extends BaseReferences<_$PosDatabase, $ExceptionEventsTable, ExceptionEventRow> {
  $$ExceptionEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $OrdersTable _orderIdTable(_$PosDatabase db) =>
      db.orders.createAlias($_aliasNameGenerator(db.exceptionEvents.orderId, db.orders.id));

  $$OrdersTableProcessedTableManager? get orderId {
    final $_column = $_itemColumn<String>('order_id');
    if ($_column == null) return null;
    final manager = $$OrdersTableTableManager(
      $_db,
      $_db.orders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_orderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $PaymentLegsTable _paymentLegIdTable(_$PosDatabase db) => db.paymentLegs.createAlias(
    $_aliasNameGenerator(db.exceptionEvents.paymentLegId, db.paymentLegs.id),
  );

  $$PaymentLegsTableProcessedTableManager? get paymentLegId {
    final $_column = $_itemColumn<String>('payment_leg_id');
    if ($_column == null) return null;
    final manager = $$PaymentLegsTableTableManager(
      $_db,
      $_db.paymentLegs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_paymentLegIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.exceptionEvents.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ExceptionEventsTableFilterComposer extends Composer<_$PosDatabase, $ExceptionEventsTable> {
  $$ExceptionEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ExceptionType, ExceptionType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get gatewayRef =>
      $composableBuilder(column: $table.gatewayRef, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get latencyDeltaMs =>
      $composableBuilder(column: $table.latencyDeltaMs, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<ExceptionStatus, ExceptionStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<StructuredReasonCode?, StructuredReasonCode, String>
  get reasonCode => $composableBuilder(
    column: $table.reasonCode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get resolvedBySupervisorId => $composableBuilder(
    column: $table.resolvedBySupervisorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get resolvedAtServerMs => $composableBuilder(
    column: $table.resolvedAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$OrdersTableFilterComposer get orderId {
    final $$OrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableFilterComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableFilterComposer get paymentLegId {
    final $$PaymentLegsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableFilterComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExceptionEventsTableOrderingComposer
    extends Composer<_$PosDatabase, $ExceptionEventsTable> {
  $$ExceptionEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get gatewayRef =>
      $composableBuilder(column: $table.gatewayRef, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get latencyDeltaMs => $composableBuilder(
    column: $table.latencyDeltaMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reasonCode =>
      $composableBuilder(column: $table.reasonCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get resolvedBySupervisorId => $composableBuilder(
    column: $table.resolvedBySupervisorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtServerMs => $composableBuilder(
    column: $table.createdAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get resolvedAtServerMs => $composableBuilder(
    column: $table.resolvedAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$OrdersTableOrderingComposer get orderId {
    final $$OrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableOrderingComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableOrderingComposer get paymentLegId {
    final $$PaymentLegsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableOrderingComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExceptionEventsTableAnnotationComposer
    extends Composer<_$PosDatabase, $ExceptionEventsTable> {
  $$ExceptionEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExceptionType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get gatewayRef =>
      $composableBuilder(column: $table.gatewayRef, builder: (column) => column);

  GeneratedColumn<int> get amountMinor =>
      $composableBuilder(column: $table.amountMinor, builder: (column) => column);

  GeneratedColumn<int> get latencyDeltaMs =>
      $composableBuilder(column: $table.latencyDeltaMs, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ExceptionStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<StructuredReasonCode?, String> get reasonCode =>
      $composableBuilder(column: $table.reasonCode, builder: (column) => column);

  GeneratedColumn<String> get resolvedBySupervisorId =>
      $composableBuilder(column: $table.resolvedBySupervisorId, builder: (column) => column);

  GeneratedColumn<int> get createdAtServerMs =>
      $composableBuilder(column: $table.createdAtServerMs, builder: (column) => column);

  GeneratedColumn<int> get resolvedAtServerMs =>
      $composableBuilder(column: $table.resolvedAtServerMs, builder: (column) => column);

  $$OrdersTableAnnotationComposer get orderId {
    final $$OrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.orders,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$OrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.orders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PaymentLegsTableAnnotationComposer get paymentLegId {
    final $$PaymentLegsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.paymentLegId,
      referencedTable: $db.paymentLegs,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PaymentLegsTableAnnotationComposer(
            $db: $db,
            $table: $db.paymentLegs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ExceptionEventsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $ExceptionEventsTable,
          ExceptionEventRow,
          $$ExceptionEventsTableFilterComposer,
          $$ExceptionEventsTableOrderingComposer,
          $$ExceptionEventsTableAnnotationComposer,
          $$ExceptionEventsTableCreateCompanionBuilder,
          $$ExceptionEventsTableUpdateCompanionBuilder,
          (ExceptionEventRow, $$ExceptionEventsTableReferences),
          ExceptionEventRow,
          PrefetchHooks Function({bool orderId, bool paymentLegId, bool currencyCode})
        > {
  $$ExceptionEventsTableTableManager(_$PosDatabase db, $ExceptionEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExceptionEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExceptionEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExceptionEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<ExceptionType> type = const Value.absent(),
                Value<String?> orderId = const Value.absent(),
                Value<String?> paymentLegId = const Value.absent(),
                Value<String> gatewayRef = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> amountMinor = const Value.absent(),
                Value<int?> latencyDeltaMs = const Value.absent(),
                Value<ExceptionStatus> status = const Value.absent(),
                Value<StructuredReasonCode?> reasonCode = const Value.absent(),
                Value<String?> resolvedBySupervisorId = const Value.absent(),
                Value<int> createdAtServerMs = const Value.absent(),
                Value<int?> resolvedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExceptionEventsCompanion(
                id: id,
                type: type,
                orderId: orderId,
                paymentLegId: paymentLegId,
                gatewayRef: gatewayRef,
                currencyCode: currencyCode,
                amountMinor: amountMinor,
                latencyDeltaMs: latencyDeltaMs,
                status: status,
                reasonCode: reasonCode,
                resolvedBySupervisorId: resolvedBySupervisorId,
                createdAtServerMs: createdAtServerMs,
                resolvedAtServerMs: resolvedAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required ExceptionType type,
                Value<String?> orderId = const Value.absent(),
                Value<String?> paymentLegId = const Value.absent(),
                required String gatewayRef,
                required String currencyCode,
                required int amountMinor,
                Value<int?> latencyDeltaMs = const Value.absent(),
                required ExceptionStatus status,
                Value<StructuredReasonCode?> reasonCode = const Value.absent(),
                Value<String?> resolvedBySupervisorId = const Value.absent(),
                required int createdAtServerMs,
                Value<int?> resolvedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExceptionEventsCompanion.insert(
                id: id,
                type: type,
                orderId: orderId,
                paymentLegId: paymentLegId,
                gatewayRef: gatewayRef,
                currencyCode: currencyCode,
                amountMinor: amountMinor,
                latencyDeltaMs: latencyDeltaMs,
                status: status,
                reasonCode: reasonCode,
                resolvedBySupervisorId: resolvedBySupervisorId,
                createdAtServerMs: createdAtServerMs,
                resolvedAtServerMs: resolvedAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$ExceptionEventsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({orderId = false, paymentLegId = false, currencyCode = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (orderId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.orderId,
                                referencedTable: $$ExceptionEventsTableReferences._orderIdTable(db),
                                referencedColumn: $$ExceptionEventsTableReferences
                                    ._orderIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (paymentLegId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.paymentLegId,
                                referencedTable: $$ExceptionEventsTableReferences
                                    ._paymentLegIdTable(db),
                                referencedColumn: $$ExceptionEventsTableReferences
                                    ._paymentLegIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (currencyCode) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.currencyCode,
                                referencedTable: $$ExceptionEventsTableReferences
                                    ._currencyCodeTable(db),
                                referencedColumn: $$ExceptionEventsTableReferences
                                    ._currencyCodeTable(db)
                                    .code,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ExceptionEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $ExceptionEventsTable,
      ExceptionEventRow,
      $$ExceptionEventsTableFilterComposer,
      $$ExceptionEventsTableOrderingComposer,
      $$ExceptionEventsTableAnnotationComposer,
      $$ExceptionEventsTableCreateCompanionBuilder,
      $$ExceptionEventsTableUpdateCompanionBuilder,
      (ExceptionEventRow, $$ExceptionEventsTableReferences),
      ExceptionEventRow,
      PrefetchHooks Function({bool orderId, bool paymentLegId, bool currencyCode})
    >;
typedef $$EodReconciliationsTableCreateCompanionBuilder =
    EodReconciliationsCompanion Function({
      required String id,
      required String shiftId,
      required int batchNumber,
      required String currencyCode,
      required int cardWalTotalMinor,
      required int cardEdcTotalMinor,
      required int cardAcquirerTotalMinor,
      required int cardVarianceMinor,
      required int qrisWalletWalTotalMinor,
      required int qrisWalletAcquirerTotalMinor,
      required int qrisWalletVarianceMinor,
      required int expectedCashMinor,
      required int countedCashMinor,
      required int cashVarianceMinor,
      Value<StructuredReasonCode?> overrideReasonCode,
      Value<String?> approvedBySupervisorId,
      required String auditPackHash,
      required int closedAtServerMs,
      Value<int> rowid,
    });
typedef $$EodReconciliationsTableUpdateCompanionBuilder =
    EodReconciliationsCompanion Function({
      Value<String> id,
      Value<String> shiftId,
      Value<int> batchNumber,
      Value<String> currencyCode,
      Value<int> cardWalTotalMinor,
      Value<int> cardEdcTotalMinor,
      Value<int> cardAcquirerTotalMinor,
      Value<int> cardVarianceMinor,
      Value<int> qrisWalletWalTotalMinor,
      Value<int> qrisWalletAcquirerTotalMinor,
      Value<int> qrisWalletVarianceMinor,
      Value<int> expectedCashMinor,
      Value<int> countedCashMinor,
      Value<int> cashVarianceMinor,
      Value<StructuredReasonCode?> overrideReasonCode,
      Value<String?> approvedBySupervisorId,
      Value<String> auditPackHash,
      Value<int> closedAtServerMs,
      Value<int> rowid,
    });

final class $$EodReconciliationsTableReferences
    extends BaseReferences<_$PosDatabase, $EodReconciliationsTable, EodReconciliationRow> {
  $$EodReconciliationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ShiftSessionsTable _shiftIdTable(_$PosDatabase db) => db.shiftSessions.createAlias(
    $_aliasNameGenerator(db.eodReconciliations.shiftId, db.shiftSessions.id),
  );

  $$ShiftSessionsTableProcessedTableManager get shiftId {
    final $_column = $_itemColumn<String>('shift_id')!;

    final manager = $$ShiftSessionsTableTableManager(
      $_db,
      $_db.shiftSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shiftIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }

  static $CurrenciesTable _currencyCodeTable(_$PosDatabase db) => db.currencies.createAlias(
    $_aliasNameGenerator(db.eodReconciliations.currencyCode, db.currencies.code),
  );

  $$CurrenciesTableProcessedTableManager get currencyCode {
    final $_column = $_itemColumn<String>('currency_code')!;

    final manager = $$CurrenciesTableTableManager(
      $_db,
      $_db.currencies,
    ).filter((f) => f.code.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_currencyCodeTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$EodReconciliationsTableFilterComposer
    extends Composer<_$PosDatabase, $EodReconciliationsTable> {
  $$EodReconciliationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get batchNumber =>
      $composableBuilder(column: $table.batchNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cardWalTotalMinor => $composableBuilder(
    column: $table.cardWalTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cardEdcTotalMinor => $composableBuilder(
    column: $table.cardEdcTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cardAcquirerTotalMinor => $composableBuilder(
    column: $table.cardAcquirerTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cardVarianceMinor => $composableBuilder(
    column: $table.cardVarianceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qrisWalletWalTotalMinor => $composableBuilder(
    column: $table.qrisWalletWalTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qrisWalletAcquirerTotalMinor => $composableBuilder(
    column: $table.qrisWalletAcquirerTotalMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qrisWalletVarianceMinor => $composableBuilder(
    column: $table.qrisWalletVarianceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedCashMinor => $composableBuilder(
    column: $table.expectedCashMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get countedCashMinor => $composableBuilder(
    column: $table.countedCashMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cashVarianceMinor => $composableBuilder(
    column: $table.cashVarianceMinor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<StructuredReasonCode?, StructuredReasonCode, String>
  get overrideReasonCode => $composableBuilder(
    column: $table.overrideReasonCode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get approvedBySupervisorId => $composableBuilder(
    column: $table.approvedBySupervisorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get auditPackHash =>
      $composableBuilder(column: $table.auditPackHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get closedAtServerMs => $composableBuilder(
    column: $table.closedAtServerMs,
    builder: (column) => ColumnFilters(column),
  );

  $$ShiftSessionsTableFilterComposer get shiftId {
    final $$ShiftSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableFilterComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableFilterComposer get currencyCode {
    final $$CurrenciesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableFilterComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EodReconciliationsTableOrderingComposer
    extends Composer<_$PosDatabase, $EodReconciliationsTable> {
  $$EodReconciliationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get batchNumber =>
      $composableBuilder(column: $table.batchNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cardWalTotalMinor => $composableBuilder(
    column: $table.cardWalTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cardEdcTotalMinor => $composableBuilder(
    column: $table.cardEdcTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cardAcquirerTotalMinor => $composableBuilder(
    column: $table.cardAcquirerTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cardVarianceMinor => $composableBuilder(
    column: $table.cardVarianceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qrisWalletWalTotalMinor => $composableBuilder(
    column: $table.qrisWalletWalTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qrisWalletAcquirerTotalMinor => $composableBuilder(
    column: $table.qrisWalletAcquirerTotalMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qrisWalletVarianceMinor => $composableBuilder(
    column: $table.qrisWalletVarianceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedCashMinor => $composableBuilder(
    column: $table.expectedCashMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get countedCashMinor => $composableBuilder(
    column: $table.countedCashMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cashVarianceMinor => $composableBuilder(
    column: $table.cashVarianceMinor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get overrideReasonCode => $composableBuilder(
    column: $table.overrideReasonCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get approvedBySupervisorId => $composableBuilder(
    column: $table.approvedBySupervisorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get auditPackHash => $composableBuilder(
    column: $table.auditPackHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get closedAtServerMs => $composableBuilder(
    column: $table.closedAtServerMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShiftSessionsTableOrderingComposer get shiftId {
    final $$ShiftSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableOrderingComposer get currencyCode {
    final $$CurrenciesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableOrderingComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EodReconciliationsTableAnnotationComposer
    extends Composer<_$PosDatabase, $EodReconciliationsTable> {
  $$EodReconciliationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get batchNumber =>
      $composableBuilder(column: $table.batchNumber, builder: (column) => column);

  GeneratedColumn<int> get cardWalTotalMinor =>
      $composableBuilder(column: $table.cardWalTotalMinor, builder: (column) => column);

  GeneratedColumn<int> get cardEdcTotalMinor =>
      $composableBuilder(column: $table.cardEdcTotalMinor, builder: (column) => column);

  GeneratedColumn<int> get cardAcquirerTotalMinor =>
      $composableBuilder(column: $table.cardAcquirerTotalMinor, builder: (column) => column);

  GeneratedColumn<int> get cardVarianceMinor =>
      $composableBuilder(column: $table.cardVarianceMinor, builder: (column) => column);

  GeneratedColumn<int> get qrisWalletWalTotalMinor =>
      $composableBuilder(column: $table.qrisWalletWalTotalMinor, builder: (column) => column);

  GeneratedColumn<int> get qrisWalletAcquirerTotalMinor =>
      $composableBuilder(column: $table.qrisWalletAcquirerTotalMinor, builder: (column) => column);

  GeneratedColumn<int> get qrisWalletVarianceMinor =>
      $composableBuilder(column: $table.qrisWalletVarianceMinor, builder: (column) => column);

  GeneratedColumn<int> get expectedCashMinor =>
      $composableBuilder(column: $table.expectedCashMinor, builder: (column) => column);

  GeneratedColumn<int> get countedCashMinor =>
      $composableBuilder(column: $table.countedCashMinor, builder: (column) => column);

  GeneratedColumn<int> get cashVarianceMinor =>
      $composableBuilder(column: $table.cashVarianceMinor, builder: (column) => column);

  GeneratedColumnWithTypeConverter<StructuredReasonCode?, String> get overrideReasonCode =>
      $composableBuilder(column: $table.overrideReasonCode, builder: (column) => column);

  GeneratedColumn<String> get approvedBySupervisorId =>
      $composableBuilder(column: $table.approvedBySupervisorId, builder: (column) => column);

  GeneratedColumn<String> get auditPackHash =>
      $composableBuilder(column: $table.auditPackHash, builder: (column) => column);

  GeneratedColumn<int> get closedAtServerMs =>
      $composableBuilder(column: $table.closedAtServerMs, builder: (column) => column);

  $$ShiftSessionsTableAnnotationComposer get shiftId {
    final $$ShiftSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.shiftId,
      referencedTable: $db.shiftSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ShiftSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.shiftSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CurrenciesTableAnnotationComposer get currencyCode {
    final $$CurrenciesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.currencyCode,
      referencedTable: $db.currencies,
      getReferencedColumn: (t) => t.code,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$CurrenciesTableAnnotationComposer(
            $db: $db,
            $table: $db.currencies,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EodReconciliationsTableTableManager
    extends
        RootTableManager<
          _$PosDatabase,
          $EodReconciliationsTable,
          EodReconciliationRow,
          $$EodReconciliationsTableFilterComposer,
          $$EodReconciliationsTableOrderingComposer,
          $$EodReconciliationsTableAnnotationComposer,
          $$EodReconciliationsTableCreateCompanionBuilder,
          $$EodReconciliationsTableUpdateCompanionBuilder,
          (EodReconciliationRow, $$EodReconciliationsTableReferences),
          EodReconciliationRow,
          PrefetchHooks Function({bool shiftId, bool currencyCode})
        > {
  $$EodReconciliationsTableTableManager(_$PosDatabase db, $EodReconciliationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EodReconciliationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EodReconciliationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EodReconciliationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shiftId = const Value.absent(),
                Value<int> batchNumber = const Value.absent(),
                Value<String> currencyCode = const Value.absent(),
                Value<int> cardWalTotalMinor = const Value.absent(),
                Value<int> cardEdcTotalMinor = const Value.absent(),
                Value<int> cardAcquirerTotalMinor = const Value.absent(),
                Value<int> cardVarianceMinor = const Value.absent(),
                Value<int> qrisWalletWalTotalMinor = const Value.absent(),
                Value<int> qrisWalletAcquirerTotalMinor = const Value.absent(),
                Value<int> qrisWalletVarianceMinor = const Value.absent(),
                Value<int> expectedCashMinor = const Value.absent(),
                Value<int> countedCashMinor = const Value.absent(),
                Value<int> cashVarianceMinor = const Value.absent(),
                Value<StructuredReasonCode?> overrideReasonCode = const Value.absent(),
                Value<String?> approvedBySupervisorId = const Value.absent(),
                Value<String> auditPackHash = const Value.absent(),
                Value<int> closedAtServerMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EodReconciliationsCompanion(
                id: id,
                shiftId: shiftId,
                batchNumber: batchNumber,
                currencyCode: currencyCode,
                cardWalTotalMinor: cardWalTotalMinor,
                cardEdcTotalMinor: cardEdcTotalMinor,
                cardAcquirerTotalMinor: cardAcquirerTotalMinor,
                cardVarianceMinor: cardVarianceMinor,
                qrisWalletWalTotalMinor: qrisWalletWalTotalMinor,
                qrisWalletAcquirerTotalMinor: qrisWalletAcquirerTotalMinor,
                qrisWalletVarianceMinor: qrisWalletVarianceMinor,
                expectedCashMinor: expectedCashMinor,
                countedCashMinor: countedCashMinor,
                cashVarianceMinor: cashVarianceMinor,
                overrideReasonCode: overrideReasonCode,
                approvedBySupervisorId: approvedBySupervisorId,
                auditPackHash: auditPackHash,
                closedAtServerMs: closedAtServerMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shiftId,
                required int batchNumber,
                required String currencyCode,
                required int cardWalTotalMinor,
                required int cardEdcTotalMinor,
                required int cardAcquirerTotalMinor,
                required int cardVarianceMinor,
                required int qrisWalletWalTotalMinor,
                required int qrisWalletAcquirerTotalMinor,
                required int qrisWalletVarianceMinor,
                required int expectedCashMinor,
                required int countedCashMinor,
                required int cashVarianceMinor,
                Value<StructuredReasonCode?> overrideReasonCode = const Value.absent(),
                Value<String?> approvedBySupervisorId = const Value.absent(),
                required String auditPackHash,
                required int closedAtServerMs,
                Value<int> rowid = const Value.absent(),
              }) => EodReconciliationsCompanion.insert(
                id: id,
                shiftId: shiftId,
                batchNumber: batchNumber,
                currencyCode: currencyCode,
                cardWalTotalMinor: cardWalTotalMinor,
                cardEdcTotalMinor: cardEdcTotalMinor,
                cardAcquirerTotalMinor: cardAcquirerTotalMinor,
                cardVarianceMinor: cardVarianceMinor,
                qrisWalletWalTotalMinor: qrisWalletWalTotalMinor,
                qrisWalletAcquirerTotalMinor: qrisWalletAcquirerTotalMinor,
                qrisWalletVarianceMinor: qrisWalletVarianceMinor,
                expectedCashMinor: expectedCashMinor,
                countedCashMinor: countedCashMinor,
                cashVarianceMinor: cashVarianceMinor,
                overrideReasonCode: overrideReasonCode,
                approvedBySupervisorId: approvedBySupervisorId,
                auditPackHash: auditPackHash,
                closedAtServerMs: closedAtServerMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), $$EodReconciliationsTableReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: ({shiftId = false, currencyCode = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (shiftId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.shiftId,
                                referencedTable: $$EodReconciliationsTableReferences._shiftIdTable(
                                  db,
                                ),
                                referencedColumn: $$EodReconciliationsTableReferences
                                    ._shiftIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (currencyCode) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.currencyCode,
                                referencedTable: $$EodReconciliationsTableReferences
                                    ._currencyCodeTable(db),
                                referencedColumn: $$EodReconciliationsTableReferences
                                    ._currencyCodeTable(db)
                                    .code,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$EodReconciliationsTableProcessedTableManager =
    ProcessedTableManager<
      _$PosDatabase,
      $EodReconciliationsTable,
      EodReconciliationRow,
      $$EodReconciliationsTableFilterComposer,
      $$EodReconciliationsTableOrderingComposer,
      $$EodReconciliationsTableAnnotationComposer,
      $$EodReconciliationsTableCreateCompanionBuilder,
      $$EodReconciliationsTableUpdateCompanionBuilder,
      (EodReconciliationRow, $$EodReconciliationsTableReferences),
      EodReconciliationRow,
      PrefetchHooks Function({bool shiftId, bool currencyCode})
    >;

class $PosDatabaseManager {
  final _$PosDatabase _db;
  $PosDatabaseManager(this._db);
  $$CurrenciesTableTableManager get currencies =>
      $$CurrenciesTableTableManager(_db, _db.currencies);
  $$TerminalConfigsTableTableManager get terminalConfigs =>
      $$TerminalConfigsTableTableManager(_db, _db.terminalConfigs);
  $$OperatorsTableTableManager get operators => $$OperatorsTableTableManager(_db, _db.operators);
  $$CatalogCategoriesTableTableManager get catalogCategories =>
      $$CatalogCategoriesTableTableManager(_db, _db.catalogCategories);
  $$CatalogItemsTableTableManager get catalogItems =>
      $$CatalogItemsTableTableManager(_db, _db.catalogItems);
  $$ShiftSessionsTableTableManager get shiftSessions =>
      $$ShiftSessionsTableTableManager(_db, _db.shiftSessions);
  $$OrdersTableTableManager get orders => $$OrdersTableTableManager(_db, _db.orders);
  $$OrderLineItemsTableTableManager get orderLineItems =>
      $$OrderLineItemsTableTableManager(_db, _db.orderLineItems);
  $$PaymentLegsTableTableManager get paymentLegs =>
      $$PaymentLegsTableTableManager(_db, _db.paymentLegs);
  $$LedgerEntriesTableTableManager get ledgerEntries =>
      $$LedgerEntriesTableTableManager(_db, _db.ledgerEntries);
  $$RefundRecordsTableTableManager get refundRecords =>
      $$RefundRecordsTableTableManager(_db, _db.refundRecords);
  $$OfflineQueueItemsTableTableManager get offlineQueueItems =>
      $$OfflineQueueItemsTableTableManager(_db, _db.offlineQueueItems);
  $$ExceptionEventsTableTableManager get exceptionEvents =>
      $$ExceptionEventsTableTableManager(_db, _db.exceptionEvents);
  $$EodReconciliationsTableTableManager get eodReconciliations =>
      $$EodReconciliationsTableTableManager(_db, _db.eodReconciliations);
}
