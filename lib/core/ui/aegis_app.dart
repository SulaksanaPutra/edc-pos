import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Root AegisTill Material 3 application shell wired with [AegisTheme.light].
///
/// When [bootstrapBuilder] is provided, displays the initial API fetch and
/// SQLite provisioning loading gate before mounting [router].
class AegisApp extends StatefulWidget {
  const AegisApp({
    required this.router,
    required this.environmentLabel,
    required this.chaosEnabled,
    this.title = 'AegisTill mPOS',
    this.bootstrapBuilder,
    super.key,
  });

  final GoRouter router;
  final String environmentLabel;
  final bool chaosEnabled;
  final String title;
  final Widget Function(BuildContext context, VoidCallback onReady)? bootstrapBuilder;

  @override
  State<AegisApp> createState() => _AegisAppState();
}

class _AegisAppState extends State<AegisApp> {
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
        theme: AegisTheme.light,
        home: Builder(builder: (innerContext) => bootstrapBuilder(innerContext, _markReady)),
      );
    }

    return MaterialApp.router(
      title: widget.title,
      debugShowCheckedModeBanner: false,
      theme: AegisTheme.light,
      routerConfig: widget.router,
    );
  }
}
