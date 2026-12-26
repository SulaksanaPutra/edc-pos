import 'dart:io';

/// SEC-01 (Tier 2): Scans a compiled release APK/AAB or symbol dump for forbidden chaos/mock markers.
/// Usage: dart run verifications/tier2/verify_prod_chaos_stripped.dart --apk=build/app/outputs/flutter-apk/app-release.apk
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
