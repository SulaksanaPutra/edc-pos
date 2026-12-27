import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFontFamilyIfPresent(String family, List<String> paths) async {
  final existing = paths.where((p) => File(p).existsSync()).toList(growable: false);
  if (existing.isEmpty) {
    return;
  }
  final loader = FontLoader(family);
  for (final path in existing) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await _loadFontFamilyIfPresent('AegisDisplay', const <String>['assets/fonts/Alata-Regular.ttf']);
  await _loadFontFamilyIfPresent('Alata', const <String>['assets/fonts/Alata-Regular.ttf']);

  const sansPaths = <String>[
    'assets/fonts/InstrumentSans-Regular.ttf',
    'assets/fonts/InstrumentSans-Medium.ttf',
    'assets/fonts/InstrumentSans-SemiBold.ttf',
    'assets/fonts/InstrumentSans-Bold.ttf',
  ];
  await _loadFontFamilyIfPresent('AegisSans', sansPaths);
  await _loadFontFamilyIfPresent('Instrument Sans', sansPaths);

  const monoPaths = <String>[
    'assets/fonts/SourceCodePro-Regular.ttf',
    'assets/fonts/SourceCodePro-Medium.ttf',
    'assets/fonts/SourceCodePro-SemiBold.ttf',
  ];
  await _loadFontFamilyIfPresent('AegisMono', monoPaths);
  await _loadFontFamilyIfPresent('Source Code Pro', monoPaths);

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    await _loadFontFamilyIfPresent('MaterialIcons', <String>[
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  }

  await testMain();
}
