import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const List<String> _forbiddenSymbols = <String>[
  'chaos_console',
  'SimulatedHalEdcAdapter',
  'SimulatedEscPosPrinterAdapter',
  'ENABLE_CHAOS=true',
];

final RegExp _appCode = RegExp(r'(^|/)lib/[^/]+/libapp\.so$');

const int _entryHeader = 0x02014b50;
const int _endHeader = 0x06054b50;

Map<String, List<int>> readZip(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  int u16(int at) => data.getUint16(at, Endian.little);
  int u32(int at) => data.getUint32(at, Endian.little);

  var end = bytes.length - 22;
  while (end >= 0 && u32(end) != _endHeader) {
    end--;
  }
  if (end < 0) {
    throw const FormatException('not a zip file');
  }
  final files = <String, List<int>>{};
  var at = u32(end + 16);
  for (var i = 0; i < u16(end + 10); i++) {
    if (u32(at) != _entryHeader) {
      throw const FormatException('broken zip file list');
    }
    final method = u16(at + 10);
    final nameLength = u16(at + 28);
    final name = utf8.decode(bytes.sublist(at + 46, at + 46 + nameLength), allowMalformed: true);
    final local = u32(at + 42);
    final start = local + 30 + u16(local + 26) + u16(local + 28);
    final content = Uint8List.sublistView(bytes, start, start + u32(at + 20));
    files[name] = switch (method) {
      0 => content,
      8 => ZLibDecoder(raw: true).convert(content),
      _ => throw FormatException('unknown compression $method for $name'),
    };
    at += 46 + nameLength + u16(at + 30) + u16(at + 32);
  }
  return files;
}

Never _fail(String message) {
  stderr.writeln('FAIL [SEC-01 Tier 2]: $message');
  exit(1);
}

void main(List<String> args) {
  final apkPath = args
      .where((arg) => arg.startsWith('--apk='))
      .map((arg) => arg.substring('--apk='.length))
      .firstOrNull;
  if (apkPath == null || !File(apkPath).existsSync()) {
    _fail('Release artifact not found ($apkPath). Build production APK first.');
  }

  final Map<String, List<int>> files;
  try {
    files = readZip(File(apkPath).readAsBytesSync());
  } on Object catch (error) {
    _fail('Cannot read $apkPath: $error');
  }
  if (!files.keys.any(_appCode.hasMatch)) {
    _fail('$apkPath has no libapp.so, so there is no release app code to check.');
  }

  final hits = <String>[
    for (final MapEntry(key: name, value: content) in files.entries)
      for (final symbol in _forbiddenSymbols)
        if (name.contains(symbol) || latin1.decode(content).contains(symbol)) '$symbol in $name',
  ];
  if (hits.isNotEmpty) {
    _fail('Production binary contains forbidden chaos/mock symbols: ${hits.join(', ')}');
  }
  stdout.writeln(
    'PASS [SEC-01 Tier 2]: Zero chaos/mock symbols in ${files.length} files of $apkPath.',
  );
}
