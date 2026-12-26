import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Root AegisTill Material 3 application shell wired with [AegisTheme.light].
class AegisApp extends StatelessWidget {
  const AegisApp({
    required this.router,
    required this.environmentLabel,
    required this.chaosEnabled,
    this.title = 'AegisTill mPOS',
    super.key,
  });

  final GoRouter router;
  final String environmentLabel;
  final bool chaosEnabled;
  final String title;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: title,
      debugShowCheckedModeBanner: false,
      theme: AegisTheme.light,
      routerConfig: router,
    );
  }
}
