import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/store_settings_gate.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/ports/master_data_sync_port.dart';

class PosApp extends StatefulWidget {
  const PosApp({
    required this.router,
    required this.environmentLabel,
    required this.chaosEnabled,
    required this.sessionContext,
    required this.masterDataSync,
    this.title = 'POS',
    this.palette = PosPalette.defaults,
    this.copy = LocalizedPosCopy.defaults,
    this.languageSession,
    this.bootstrapBuilder,
    super.key,
  });

  final GoRouter router;
  final String environmentLabel;
  final bool chaosEnabled;
  final SessionContext sessionContext;
  final MasterDataSyncPort masterDataSync;
  final String title;
  final PosPalette palette;
  final LocalizedPosCopy copy;
  final LanguageSession? languageSession;
  final Widget Function(BuildContext context, VoidCallback onReady)? bootstrapBuilder;

  @override
  State<PosApp> createState() => _PosAppState();
}

class _PosAppState extends State<PosApp> {
  static final List<Locale> _supportedLocales = <Locale>[
    for (final language in AppLanguage.values) Locale(language.wireValue),
  ];

  bool _isBootstrapped = false;

  @override
  void initState() {
    super.initState();
    _isBootstrapped = widget.bootstrapBuilder == null;
  }

  void _markReady() {
    if (!mounted || _isBootstrapped) {
      return;
    }
    setState(() {
      _isBootstrapped = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final languageSession = widget.languageSession;
    if (languageSession == null) {
      return _buildApp(AppLanguage.fallback);
    }
    return ListenableBuilder(
      listenable: languageSession,
      builder: (context, _) => _buildApp(languageSession.language),
    );
  }

  Widget _buildApp(AppLanguage language) {
    final theme = PosTheme.fromPalette(
      widget.palette,
      copy: widget.copy.forLanguage(language),
      strings: PosStrings.forLanguage(language),
    );
    final bootstrapBuilder = widget.bootstrapBuilder;
    if (!_isBootstrapped && bootstrapBuilder != null) {
      return MaterialApp(
        title: widget.title,
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: Locale(language.wireValue),
        supportedLocales: _supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(builder: (innerContext) => bootstrapBuilder(innerContext, _markReady)),
      );
    }

    return MaterialApp.router(
      title: widget.title,
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: Locale(language.wireValue),
      supportedLocales: _supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: widget.router,
      builder: (context, child) => StoreSettingsGate(
        sessionContext: widget.sessionContext,
        masterDataSync: widget.masterDataSync,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
