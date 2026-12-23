import 'dart:io';

/// Parsed representation of a single member (method or getter) on a port class.
final class PortMember {
  const PortMember({
    required this.name,
    required this.returnType,
    required this.signature,
    required this.isGetter,
  });

  final String name;
  final String returnType;
  final String signature;
  final bool isGetter;
}

/// Parsed representation of a single Hexagonal port interface declaration.
final class PortContract {
  const PortContract({
    required this.name,
    required this.filePath,
    required this.members,
  });

  final String name;
  final String filePath;
  final List<PortMember> members;
}

void main(List<String> args) {
  var portsDir = 'lib/ports';
  var outputPath = 'docs/generated/port-contracts.md';

  for (final arg in args) {
    if (arg.startsWith('--ports-dir=')) {
      portsDir = arg.substring('--ports-dir='.length);
    } else if (arg.startsWith('--output=')) {
      outputPath = arg.substring('--output='.length);
    } else if (arg == '--help' || arg == '-h') {
      stdout.writeln(
        'Usage: dart run tool/docs/generate_port_contracts.dart '
        '[--ports-dir=lib/ports] [--output=docs/generated/port-contracts.md]',
      );
      return;
    } else {
      stderr.writeln('Unknown argument: $arg');
      exitCode = 2;
      return;
    }
  }

  final directory = Directory(portsDir);
  if (!directory.existsSync()) {
    stderr.writeln('Ports directory not found: $portsDir');
    exitCode = 1;
    return;
  }

  final markdown = generatePortContractsMarkdown(portsDir);
  final outFile = File(outputPath);
  outFile.parent.createSync(recursive: true);
  outFile.writeAsStringSync(markdown);
  stdout.writeln('Generated $outputPath');
}

/// Reads all `*.dart` files under [portsDirPath], parses every abstract
/// Hexagonal port contract, sorts ports and members lexicographically, and
/// renders deterministic Markdown with zero timestamps.
String generatePortContractsMarkdown(String portsDirPath) {
  final directory = Directory(portsDirPath);
  final dartFiles = directory
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList()
    ..sort((a, b) => _normalizePath(a.path).compareTo(_normalizePath(b.path)));

  final contracts = <PortContract>[];
  for (final file in dartFiles) {
    final normalizedPath = _relativePortPath(file.path, portsDirPath);
    final source = file.readAsStringSync();
    contracts.addAll(extractPortContracts(source, filePath: normalizedPath));
  }

  contracts.sort((a, b) => a.name.compareTo(b.name));

  final buffer = StringBuffer()
    ..writeln('# Hexagonal Port Contracts')
    ..writeln()
    ..writeln('> Generated deterministically by `tool/docs/generate_port_contracts.dart`.')
    ..writeln('> Do not edit manually. Contains zero timestamps so repeated runs produce zero-byte diffs.')
    ..writeln()
    ..writeln('## Summary')
    ..writeln()
    ..writeln('| Port | Source | Members |')
    ..writeln('|---|---|---|');

  for (final contract in contracts) {
    buffer.writeln(
      '| `${contract.name}` | `${contract.filePath}` | ${contract.members.length} |',
    );
  }

  for (final contract in contracts) {
    buffer
      ..writeln()
      ..writeln('## `${contract.name}`')
      ..writeln()
      ..writeln('- **Source:** `${contract.filePath}`')
      ..writeln()
      ..writeln('| Member | Return Type | Signature |')
      ..writeln('|---|---|---|');

    for (final member in contract.members) {
      final escapedReturn = _escapePipe(member.returnType);
      final escapedSig = _escapePipe(member.signature);
      buffer.writeln('| `${member.name}` | `$escapedReturn` | `$escapedSig` |');
    }
  }

  return buffer.toString();
}

/// Extracts all `abstract interface class` and `abstract class` port
/// declarations from Dart [source] text without external packages.
List<PortContract> extractPortContracts(
  String source, {
  required String filePath,
}) {
  final stripped = _stripComments(source);
  final classPattern = RegExp(
    r'\babstract\s+(?:interface\s+)?class\s+([A-Za-z_][A-Za-z0-9_]*)\s*\{',
  );

  final contracts = <PortContract>[];
  for (final match in classPattern.allMatches(stripped)) {
    final className = match.group(1);
    if (className == null) {
      continue;
    }
    final openBraceIndex = match.end - 1;
    final closeBraceIndex = _findMatchingBrace(stripped, openBraceIndex);
    if (closeBraceIndex == -1) {
      continue;
    }
    final body = stripped.substring(openBraceIndex + 1, closeBraceIndex);
    final members = _parseClassMembers(body)
      ..sort((a, b) => a.name.compareTo(b.name));

    contracts.add(
      PortContract(
        name: className,
        filePath: filePath,
        members: members,
      ),
    );
  }
  return contracts;
}

List<PortMember> _parseClassMembers(String body) {
  final members = <PortMember>[];
  final statement = StringBuffer();
  var parenDepth = 0;
  var braceDepth = 0;
  var angleDepth = 0;

  for (var i = 0; i < body.length; i++) {
    final ch = body[i];
    if (ch == '(') {
      parenDepth++;
    } else if (ch == ')') {
      parenDepth = parenDepth > 0 ? parenDepth - 1 : 0;
    } else if (ch == '{') {
      braceDepth++;
    } else if (ch == '}') {
      braceDepth = braceDepth > 0 ? braceDepth - 1 : 0;
    } else if (ch == '<') {
      angleDepth++;
    } else if (ch == '>') {
      angleDepth = angleDepth > 0 ? angleDepth - 1 : 0;
    }

    if (ch == ';' && parenDepth == 0 && braceDepth == 0 && angleDepth == 0) {
      final raw = _normalizeWhitespace(statement.toString());
      statement.clear();
      if (raw.isEmpty) {
        continue;
      }
      final member = _parseMemberSignature(raw);
      if (member != null) {
        members.add(member);
      }
    } else {
      statement.write(ch);
    }
  }
  return members;
}

PortMember? _parseMemberSignature(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'^@\w+(?:\([^)]*\))?\s*'), '');

  final getterMatch = RegExp(
    r'^(.+?)\s+get\s+([A-Za-z_][A-Za-z0-9_]*)$',
  ).firstMatch(cleaned);
  if (getterMatch != null) {
    final returnType = _normalizeWhitespace(getterMatch.group(1) ?? '');
    final name = getterMatch.group(2) ?? '';
    return PortMember(
      name: name,
      returnType: returnType,
      signature: '$returnType get $name;',
      isGetter: true,
    );
  }

  final parenStart = cleaned.indexOf('(');
  if (parenStart == -1) {
    return null;
  }

  final prefix = cleaned.substring(0, parenStart).trim();
  final paramsPart = cleaned.substring(parenStart);
  final nameMatch = RegExp(r'([A-Za-z_][A-Za-z0-9_]*)$').firstMatch(prefix);
  if (nameMatch == null) {
    return null;
  }

  final name = nameMatch.group(1) ?? '';
  final returnType = _normalizeWhitespace(
    prefix.substring(0, nameMatch.start),
  );
  final normalizedParams = _normalizeParams(paramsPart);
  final signature = returnType.isEmpty
      ? '$name$normalizedParams;'
      : '$returnType $name$normalizedParams;';

  return PortMember(
    name: name,
    returnType: returnType.isEmpty ? 'dynamic' : returnType,
    signature: signature,
    isGetter: false,
  );
}

String _normalizeParams(String rawParams) {
  final compact = _normalizeWhitespace(rawParams)
      .replaceAll('( ', '(')
      .replaceAll(' )', ')')
      .replaceAll('{ ', '{')
      .replaceAll(' }', '}')
      .replaceAll('[ ', '[')
      .replaceAll(' ]', ']')
      .replaceAll(' ,', ',')
      .replaceAll(',}', '}')
      .replaceAll(', }', '}')
      .replaceAll(',]', ']')
      .replaceAll(', ]', ']');
  return compact;
}

String _stripComments(String source) {
  final buffer = StringBuffer();
  var i = 0;
  final length = source.length;
  var inSingleQuote = false;
  var inDoubleQuote = false;

  while (i < length) {
    final ch = source[i];
    final next = i + 1 < length ? source[i + 1] : '';

    if (inSingleQuote) {
      buffer.write(ch);
      if (ch == r'\' && i + 1 < length) {
        buffer.write(next);
        i += 2;
        continue;
      }
      if (ch == "'") {
        inSingleQuote = false;
      }
      i++;
      continue;
    }

    if (inDoubleQuote) {
      buffer.write(ch);
      if (ch == r'\' && i + 1 < length) {
        buffer.write(next);
        i += 2;
        continue;
      }
      if (ch == '"') {
        inDoubleQuote = false;
      }
      i++;
      continue;
    }

    if (ch == '/' && next == '/') {
      i += 2;
      while (i < length && source[i] != '\n') {
        i++;
      }
      continue;
    }

    if (ch == '/' && next == '*') {
      i += 2;
      while (i + 1 < length && !(source[i] == '*' && source[i + 1] == '/')) {
        i++;
      }
      i += 2;
      continue;
    }

    if (ch == "'") {
      inSingleQuote = true;
    } else if (ch == '"') {
      inDoubleQuote = true;
    }
    buffer.write(ch);
    i++;
  }
  return buffer.toString();
}

int _findMatchingBrace(String source, int openIndex) {
  var depth = 0;
  for (var i = openIndex; i < source.length; i++) {
    final ch = source[i];
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
      if (depth == 0) {
        return i;
      }
    }
  }
  return -1;
}

String _normalizeWhitespace(String input) =>
    input.replaceAll(RegExp(r'\s+'), ' ').trim();

String _normalizePath(String path) => path.replaceAll(r'\', '/');

String _relativePortPath(String fullPath, String portsDirPath) {
  final normFull = _normalizePath(fullPath);
  final normDir = _normalizePath(portsDirPath).replaceAll(RegExp(r'/+$'), '');
  final fileName = normFull.substring(normFull.lastIndexOf('/') + 1);
  if (normDir == 'lib/ports' || normDir.endsWith('/lib/ports')) {
    return 'lib/ports/$fileName';
  }
  return '$normDir/$fileName';
}

String _escapePipe(String value) => value.replaceAll('|', r'\|');
