import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/theme/theme.dart';

class PosApp extends StatefulWidget {
  const PosApp({
    required this.router,
    required this.environmentLabel,
    required this.chaosEnabled,
    this.title = 'POS',
    this.bootstrapBuilder,
    super.key,
  });

  final GoRouter router;
  final String environmentLabel;
  final bool chaosEnabled;
  final String title;
  final Widget Function(BuildContext context, VoidCallback onReady)? bootstrapBuilder;

  @override
  State<PosApp> createState() => _PosAppState();
}

class _PosAppState extends State<PosApp> {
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
    final bootstrapBuilder = widget.bootstrapBuilder;
    if (!_isBootstrapped && bootstrapBuilder != null) {
      return MaterialApp(
        title: widget.title,
        debugShowCheckedModeBanner: false,
        theme: PosTheme.light,
        home: Builder(builder: (innerContext) => bootstrapBuilder(innerContext, _markReady)),
      );
    }

    return MaterialApp.router(
      title: widget.title,
      debugShowCheckedModeBanner: false,
      theme: PosTheme.light,
      routerConfig: widget.router,
    );
  }
}
