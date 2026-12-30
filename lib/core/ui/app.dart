import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/theme.dart';

class PosApp extends StatefulWidget {
  const PosApp({
    required this.router,
    required this.environmentLabel,
    required this.chaosEnabled,
    this.title = 'POS',
    this.palette = PosPalette.defaults,
    this.copy = PosCopy.defaults,
    this.bootstrapBuilder,
    super.key,
  });

  final GoRouter router;
  final String environmentLabel;
  final bool chaosEnabled;
  final String title;
  final PosPalette palette;
  final PosCopy copy;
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
    final theme = PosTheme.fromPalette(widget.palette, copy: widget.copy);
    final bootstrapBuilder = widget.bootstrapBuilder;
    if (!_isBootstrapped && bootstrapBuilder != null) {
      return MaterialApp(
        title: widget.title,
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Builder(builder: (innerContext) => bootstrapBuilder(innerContext, _markReady)),
      );
    }

    return MaterialApp.router(
      title: widget.title,
      debugShowCheckedModeBanner: false,
      theme: theme,
      routerConfig: widget.router,
    );
  }
}
