import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/tenants/senja/senja_profile.dart';
import 'package:qr_flutter/qr_flutter.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance() + 0.05;
  final second = b.computeLuminance() + 0.05;
  return math.max(first, second) / math.min(first, second);
}

void main() {
  setUp(() => PosTokenResolver.activate(SenjaProfile.profile.tokens));
  tearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));

  test('Senja builds a dark theme and the other stores stay light', () {
    expect(PosTheme.build().brightness, Brightness.dark);
    PosTokenResolver.activate(PosTokenResolver.defaults);
    expect(PosTheme.build().brightness, Brightness.light);
  });

  test('Senja text is readable on every background it is used on', () {
    final pairs = <String, (Color, Color)>{
      for (final (name, background) in <(String, Color)>[
        ('surface', PosColors.surface),
        ('surfaceContainer', PosColors.surfaceContainer),
        ('surfaceSubtle', PosColors.surfaceSubtle),
      ]) ...<String, (Color, Color)>{
        'onSurface on $name': (PosColors.onSurface, background),
        'onSurfaceVariant on $name': (PosColors.onSurfaceVariant, background),
        'primary on $name': (PosColors.primary, background),
        'onPrimaryContainer on $name': (PosColors.onPrimaryContainer, background),
        'error on $name': (PosColors.error, background),
        'onErrorContainer on $name': (PosColors.onErrorContainer, background),
        'onWarningContainer on $name': (PosColors.onWarningContainer, background),
      },
      'onPrimary': (PosColors.onPrimary, PosColors.primary),
      'onPrimaryContainer': (PosColors.onPrimaryContainer, PosColors.primaryContainer),
      'onSuccess': (PosColors.onSuccess, PosColors.success),
      'onSuccessContainer': (PosColors.onSuccessContainer, PosColors.successContainer),
      'onWarning': (PosColors.onWarning, PosColors.warning),
      'onWarningContainer': (PosColors.onWarningContainer, PosColors.warningContainer),
      'onError': (PosColors.onError, PosColors.error),
      'onErrorContainer': (PosColors.onErrorContainer, PosColors.errorContainer),
      'onSelected': (PosColors.onSelected, PosColors.selected),
      'onSurface on selectedSegment': (PosColors.onSurface, PosColors.selectedSegment),
      'onOffline': (PosColors.onOffline, PosColors.offline),
      'onCameraBackdrop': (PosColors.onCameraBackdrop, PosColors.cameraBackdrop),
    };
    for (final MapEntry(key: name, value: (foreground, background)) in pairs.entries) {
      expect(_contrast(foreground, background), greaterThanOrEqualTo(4.5), reason: name);
    }
  });

  testWidgets('payment codes stay dark on white so phones can scan them', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: PosTheme.build(),
        home: const Scaffold(body: PosQrCanvas(data: '00020101021226590014COM.POS')),
      ),
    );
    final code = tester.widget<QrImageView>(find.byType(QrImageView));
    final modules = code.dataModuleStyle.color ?? Colors.white;
    expect(code.backgroundColor.computeLuminance(), greaterThan(0.9));
    expect(_contrast(modules, code.backgroundColor), greaterThan(12));
    expect(code.eyeStyle.color, modules);
  });

  test('every code on screen uses the scannable colors', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => file.readAsStringSync().contains('QrImageView('));
    expect(files, isNotEmpty);
    for (final file in files) {
      final source = file.readAsStringSync();
      final code = source.substring(source.indexOf('QrImageView('));
      final drawing = code.substring(0, code.indexOf('dataModuleShape') + 200);
      expect(drawing, contains('backgroundColor: PosColors.codeBackground'), reason: file.path);
      expect(
        'PosColors.codeForeground'.allMatches(drawing),
        hasLength(greaterThanOrEqualTo(2)),
        reason: file.path,
      );
    }
  });
}
