import 'dart:io';

void main(List<String> args) {
  String? apkPath;
  for (final a in args) {
    if (a.startsWith('--apk=')) apkPath = a.substring('--apk='.length);
  }
  if (apkPath == null || !File(apkPath).existsSync()) {
    stderr.writeln(
      'FAIL [SEC-01 Tier 2]: Release artifact not found ($apkPath). Build production APK first.',
    );
    exit(1);
  }

  final bytes = File(apkPath).readAsBytesSync();
  final ascii = String.fromCharCodes(bytes.where((b) => b >= 32 && b <= 126));
  final forbiddenSymbols = [
    'chaos_console',
    'SimulatedHalEdcAdapter',
    'SimulatedEscPosPrinterAdapter',
    'ENABLE_CHAOS=true',
  ];

  final hits = forbiddenSymbols.where(ascii.contains).toList();
  if (hits.isNotEmpty) {
    stderr.writeln(
      'FAIL [SEC-01 Tier 2]: Production binary contains forbidden chaos/mock symbols: ${hits.join(', ')}',
    );
    exit(1);
  }
  stdout.writeln('PASS [SEC-01 Tier 2]: Zero chaos/mock symbols found in $apkPath.');
}
