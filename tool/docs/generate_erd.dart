import 'dart:convert';
import 'dart:io';

const Map<String, String> _sqlTypeByColumnKind = <String, String>{
  'TextColumn': 'TEXT',
  'Int64Column': 'INTEGER',
  'IntColumn': 'INTEGER',
  'BoolColumn': 'INTEGER',
  'RealColumn': 'REAL',
  'DateTimeColumn': 'INTEGER',
  'BlobColumn': 'BLOB',
};

void main(List<String> args) {
  final root = _resolveArg(args, '--root=', Directory.current.path);
  final schemaPath = _resolveArg(
    args,
    '--schema=',
    '$root/lib/adapters/database/database_schema.dart',
  );
  final versionRaw = _resolveArg(args, '--version=', '1');
  final schemaVersion = int.tryParse(versionRaw) ?? 1;
  final snapshotOut = _resolveArg(
    args,
    '--snapshot-out=',
    '$root/drift_schemas/drift_schema_v$schemaVersion.json',
  );
  final erdOut = _resolveArg(
    args,
    '--erd-out=',
    '$root/docs/generated/erd.md',
  );

  final schemaFile = File(schemaPath);
  if (!schemaFile.existsSync()) {
    stderr.writeln('ERROR: Schema source not found: $schemaPath');
    exit(1);
  }

  final tables = schemaPath.endsWith('.json')
      ? _parseSchemaSnapshotJson(schemaFile.readAsStringSync())
      : _parseDriftTableSource(schemaFile.readAsStringSync());

  if (tables.isEmpty) {
    stderr.writeln('ERROR: No Drift tables extracted from $schemaPath');
    exit(1);
  }

  final snapshotJson = renderSchemaSnapshotJson(
    schemaVersion: schemaVersion,
    tables: tables,
  );
  final erdMarkdown = renderMermaidErd(
    schemaVersion: schemaVersion,
    tables: tables,
  );

  _writeFileEnsuringParent(snapshotOut, snapshotJson);
  _writeFileEnsuringParent(erdOut, erdMarkdown);

  stdout.writeln(
    'Generated ERD (${tables.length} tables) -> $erdOut and $snapshotOut',
  );
}

class ErdColumn {
  const ErdColumn({
    required this.name,
    required this.sqlType,
    required this.nullable,
    required this.primaryKey,
    required this.unique,
    this.enumType,
    this.refTable,
    this.refColumn,
    this.onDelete,
  });

  final String name;
  final String sqlType;
  final bool nullable;
  final bool primaryKey;
  final bool unique;
  final String? enumType;
  final String? refTable;
  final String? refColumn;
  final String? onDelete;

  Map<String, Object> toSortedJson() {
    final map = <String, Object>{
      'name': name,
      'nullable': nullable,
      'primaryKey': primaryKey,
    };
    final currentEnum = enumType;
    if (currentEnum != null) {
      map['enumType'] = currentEnum;
    }
    final targetTable = refTable;
    final targetColumn = refColumn;
    final deleteAction = onDelete;
    if (targetTable != null && targetColumn != null && deleteAction != null) {
      map['references'] = <String, Object>{
        'column': targetColumn,
        'onDelete': deleteAction,
        'table': targetTable,
      };
    }
    map['type'] = sqlType;
    map['unique'] = unique;
    return map;
  }
}

class ErdTable {
  const ErdTable({
    required this.name,
    required this.className,
    required this.primaryKey,
    required this.columns,
  });

  final String name;
  final String className;
  final List<String> primaryKey;
  final List<ErdColumn> columns;

  Map<String, Object> toSortedJson() => <String, Object>{
        'className': className,
        'columns': columns.map((c) => c.toSortedJson()).toList(),
        'name': name,
        'primaryKey': primaryKey,
      };
}

class _ErdRelation {
  const _ErdRelation({
    required this.parentTable,
    required this.parentColumn,
    required this.childTable,
    required this.childColumn,
    required this.cardinality,
    required this.onDelete,
  });

  final String parentTable;
  final String parentColumn;
  final String childTable;
  final String childColumn;
  final String cardinality;
  final String onDelete;
}

List<ErdTable> _parseSchemaSnapshotJson(String rawJson) {
  final decoded = jsonDecode(rawJson);
  if (decoded is! Map<String, dynamic>) {
    return const <ErdTable>[];
  }
  final rawTables = decoded['tables'];
  if (rawTables is! List<dynamic>) {
    return const <ErdTable>[];
  }

  final tables = <ErdTable>[];
  for (final item in rawTables) {
    if (item is! Map<String, dynamic>) {
      continue;
    }
    final tableName = item['name'];
    final className = item['className'];
    if (tableName is! String || className is! String) {
      continue;
    }
    final pks = <String>[];
    final rawPks = item['primaryKey'];
    if (rawPks is List<dynamic>) {
      for (final pk in rawPks) {
        if (pk is String) {
          pks.add(pk);
        }
      }
    }
    pks.sort();

    final cols = <ErdColumn>[];
    final rawCols = item['columns'];
    if (rawCols is List<dynamic>) {
      for (final colItem in rawCols) {
        if (colItem is! Map<String, dynamic>) {
          continue;
        }
        final colName = colItem['name'];
        final colType = colItem['type'];
        if (colName is! String || colType is! String) {
          continue;
        }
        String? refTable;
        String? refColumn;
        String? onDelete;
        final rawRef = colItem['references'];
        if (rawRef is Map<String, dynamic>) {
          final rt = rawRef['table'];
          final rc = rawRef['column'];
          final od = rawRef['onDelete'];
          if (rt is String && rc is String) {
            refTable = rt;
            refColumn = rc;
            onDelete = od is String ? od : 'NO_ACTION';
          }
        }
        final enumVal = colItem['enumType'];
        cols.add(
          ErdColumn(
            name: colName,
            sqlType: colType,
            nullable: colItem['nullable'] == true,
            primaryKey: colItem['primaryKey'] == true || pks.contains(colName),
            unique: colItem['unique'] == true,
            enumType: enumVal is String ? enumVal : null,
            refTable: refTable,
            refColumn: refColumn,
            onDelete: onDelete,
          ),
        );
      }
    }
    cols.sort((a, b) => a.name.compareTo(b.name));
    tables.add(
      ErdTable(
        name: tableName,
        className: className,
        primaryKey: pks,
        columns: cols,
      ),
    );
  }

  tables.sort((a, b) => a.name.compareTo(b.name));
  return tables;
}

List<ErdTable> _parseDriftTableSource(String source) {
  final tableRx = RegExp(r'class\s+(\w+)\s+extends\s+Table\s*\{');
  final colRx = RegExp(
    '(TextColumn|Int64Column|IntColumn|BoolColumn|RealColumn|DateTimeColumn|BlobColumn)'
    r'\s+get\s+(\w+)\s*=>\s*([\s\S]*?);',
  );
  final pkRx = RegExp(r'Set<Column<Object>>\s+get\s+primaryKey\s*=>[^{]*\{([^}]+)\}');
  final fkRx = RegExp(
    r'\.references\(\s*(\w+)\s*,\s*#(\w+)(?:,\s*onDelete:\s*KeyAction\.(\w+))?\s*\)',
  );
  final enumRx = RegExp(r'textEnum<(\w+)>\(\)');

  final tables = <ErdTable>[];
  for (final match in tableRx.allMatches(source)) {
    final className = match.group(1);
    if (className == null) {
      continue;
    }
    final tableName = _toSnakeCase(className);
    final body = _extractBraceBody(source, match.end);
    final pks = <String>[];
    final pkMatch = pkRx.firstMatch(body);
    if (pkMatch != null) {
      final pkBody = pkMatch.group(1);
      if (pkBody != null) {
        for (final part in pkBody.split(',')) {
          final trimmed = part.trim();
          if (trimmed.isNotEmpty) {
            pks.add(_toSnakeCase(trimmed));
          }
        }
      }
    }
    pks.sort();

    final cols = <ErdColumn>[];
    for (final colMatch in colRx.allMatches(body)) {
      final colKind = colMatch.group(1);
      final dartName = colMatch.group(2);
      final expr = colMatch.group(3);
      if (colKind == null || dartName == null || expr == null) {
        continue;
      }
      final colName = _toSnakeCase(dartName);
      final sqlType = _sqlTypeByColumnKind[colKind] ?? 'TEXT';
      final nullable = expr.contains('.nullable()');
      final unique = expr.toUpperCase().contains('UNIQUE') || expr.contains('.unique()');
      final enumType = enumRx.firstMatch(expr)?.group(1);

      String? refTable;
      String? refColumn;
      String? onDelete;
      final fkMatch = fkRx.firstMatch(expr);
      if (fkMatch != null) {
        final rawTarget = fkMatch.group(1);
        final rawColumn = fkMatch.group(2);
        final rawDelete = fkMatch.group(3) ?? 'noAction';
        if (rawTarget != null && rawColumn != null) {
          refTable = _toSnakeCase(rawTarget);
          refColumn = _toSnakeCase(rawColumn);
          onDelete = _toSnakeCase(rawDelete).toUpperCase();
        }
      }

      cols.add(
        ErdColumn(
          name: colName,
          sqlType: sqlType,
          nullable: nullable,
          primaryKey: pks.contains(colName),
          unique: unique,
          enumType: enumType,
          refTable: refTable,
          refColumn: refColumn,
          onDelete: onDelete,
        ),
      );
    }

    cols.sort((a, b) => a.name.compareTo(b.name));
    tables.add(
      ErdTable(
        name: tableName,
        className: className,
        primaryKey: pks,
        columns: cols,
      ),
    );
  }

  tables.sort((a, b) => a.name.compareTo(b.name));
  return tables;
}

String renderSchemaSnapshotJson({
  required int schemaVersion,
  required List<ErdTable> tables,
}) {
  final payload = <String, Object>{
    'schemaVersion': schemaVersion,
    'tables': tables.map((t) => t.toSortedJson()).toList(),
  };
  final encoded = const JsonEncoder.withIndent('  ').convert(payload);
  return '$encoded\n';
}

String renderMermaidErd({
  required int schemaVersion,
  required List<ErdTable> tables,
}) {
  final out = StringBuffer()
    ..writeln('# Database Entity-Relationship Diagram (Generated)')
    ..writeln()
    ..writeln('> Generated deterministically by `tool/docs/generate_erd.dart` (ADR-0005).')
    ..writeln(
      '> Do not edit manually; re-run `dart run tool/docs/generate_erd.dart` after schema changes.',
    )
    ..writeln()
    ..writeln('- **Schema version:** `$schemaVersion`')
    ..writeln('- **Tables:** `${tables.length}`')
    ..writeln()
    ..writeln('```mermaid')
    ..writeln('erDiagram');

  final relations = <_ErdRelation>[];
  for (final table in tables) {
    out.writeln('  ${table.name} {');
    for (final col in table.columns) {
      final tags = <String>[];
      if (col.primaryKey) {
        tags.add('PK');
      }
      final refTable = col.refTable;
      final refColumn = col.refColumn;
      final onDelete = col.onDelete;
      if (refTable != null && refColumn != null && onDelete != null) {
        tags.add('FK');
        relations.add(
          _ErdRelation(
            parentTable: refTable,
            parentColumn: refColumn,
            childTable: table.name,
            childColumn: col.name,
            cardinality: col.nullable ? '|o--o{' : '||--o{',
            onDelete: onDelete,
          ),
        );
      }
      if (col.unique) {
        tags.add('UK');
      }
      final tagSuffix = tags.isEmpty ? '' : ' ${tags.join(',')}';
      final notes = <String>[];
      final enumType = col.enumType;
      if (enumType != null) {
        notes.add(enumType);
      }
      if (col.nullable) {
        notes.add('nullable');
      }
      final noteSuffix = notes.isEmpty ? '' : ' "${notes.join(', ')}"';
      out.writeln('    ${col.sqlType} ${col.name}$tagSuffix$noteSuffix');
    }
    out.writeln('  }');
  }

  relations.sort((a, b) {
    final byParent = a.parentTable.compareTo(b.parentTable);
    if (byParent != 0) {
      return byParent;
    }
    final byChild = a.childTable.compareTo(b.childTable);
    if (byChild != 0) {
      return byChild;
    }
    final byCol = a.childColumn.compareTo(b.childColumn);
    if (byCol != 0) {
      return byCol;
    }
    return a.parentColumn.compareTo(b.parentColumn);
  });

  if (relations.isNotEmpty) {
    out.writeln();
    for (final rel in relations) {
      out.writeln(
        '  ${rel.parentTable} ${rel.cardinality} ${rel.childTable} : '
        '"${rel.childColumn} -> ${rel.parentColumn} (${rel.onDelete})"',
      );
    }
  }

  out
    ..writeln('```')
    ..writeln()
    ..writeln('## Constraints Summary')
    ..writeln()
    ..writeln('| Table | Primary Key | Unique Columns | Foreign Keys |')
    ..writeln('| --- | --- | --- | --- |');

  for (final table in tables) {
    final pkText = table.primaryKey.isEmpty ? 'none' : table.primaryKey.join(', ');
    final uks = table.columns.where((c) => c.unique).map((c) => c.name).toList()..sort();
    final ukText = uks.isEmpty ? 'none' : uks.join(', ');
    final fks = <String>[];
    for (final col in table.columns) {
      final rt = col.refTable;
      final rc = col.refColumn;
      final od = col.onDelete;
      if (rt != null && rc != null && od != null) {
        fks.add('${col.name} -> $rt.$rc ($od)');
      }
    }
    fks.sort();
    final fkText = fks.isEmpty ? 'none' : fks.join('; ');
    out.writeln('| `${table.name}` | `$pkText` | $ukText | $fkText |');
  }

  return out.toString();
}

String _extractBraceBody(String source, int startAfterOpenBrace) {
  var depth = 1;
  var index = startAfterOpenBrace;
  while (index < source.length && depth > 0) {
    final ch = source[index];
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
    }
    index++;
  }
  return source.substring(startAfterOpenBrace, index > startAfterOpenBrace ? index - 1 : index);
}

String _toSnakeCase(String input) {
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    final isUpper = ch != ch.toLowerCase() && ch == ch.toUpperCase();
    if (i > 0 && isUpper) {
      final prev = input[i - 1];
      final prevIsLowerOrDigit = prev == prev.toLowerCase();
      if (prevIsLowerOrDigit) {
        buffer.write('_');
      }
    }
    buffer.write(ch.toLowerCase());
  }
  return buffer.toString();
}

String _resolveArg(List<String> args, String prefix, String fallback) {
  for (final arg in args) {
    if (arg.startsWith(prefix)) {
      return arg.substring(prefix.length);
    }
  }
  return fallback;
}

void _writeFileEnsuringParent(String path, String content) {
  final file = File(path);
  final parent = file.parent;
  if (!parent.existsSync()) {
    parent.createSync(recursive: true);
  }
  file.writeAsStringSync(content);
}
