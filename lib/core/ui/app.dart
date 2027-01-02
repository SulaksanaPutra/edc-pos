import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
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
      return _LocalizedApp(
        app: widget,
        language: AppLanguage.fallback,
        isBootstrapped: _isBootstrapped,
        supportedLocales: _supportedLocales,
        onReady: _markReady,
      );
    }
    return AnimatedBuilder(
      animation: languageSession,
      builder: (context, _) => _LocalizedApp(
        app: widget,
        language: languageSession.language,
        isBootstrapped: _isBootstrapped,
        supportedLocales: _supportedLocales,
        onReady: _markReady,
      ),
    );
  }
}

class _LocalizedApp extends StatelessWidget {
  const _LocalizedApp({
    required this.app,
    required this.language,
    required this.isBootstrapped,
    required this.supportedLocales,
    required this.onReady,
  });

  final PosApp app;
  final AppLanguage language;
  final bool isBootstrapped;
  final List<Locale> supportedLocales;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    final theme = PosTheme.build(
      copy: app.copy.forLanguage(language),
      strings: PosStrings.forLanguage(language),
    );
    final bootstrapBuilder = app.bootstrapBuilder;
    if (!isBootstrapped && bootstrapBuilder != null) {
      return MaterialApp(
        title: app.title,
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: Locale(language.wireValue),
        supportedLocales: supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(builder: (innerContext) => bootstrapBuilder(innerContext, onReady)),
      );
    }

    return MaterialApp.router(
      title: app.title,
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: Locale(language.wireValue),
      supportedLocales: supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: app.router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarBrightness: theme.brightness,
          statusBarIconBrightness: theme.brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
        ),
        child: StoreSettingsGate(
          sessionContext: app.sessionContext,
          masterDataSync: app.masterDataSync,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
