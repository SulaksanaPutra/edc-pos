import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';

class TenantSetupRequiredApp extends StatelessWidget {
  const TenantSetupRequiredApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PosTheme.light,
      home: const Scaffold(
        backgroundColor: PosColors.surface,
        body: SafeArea(
          child: PosEmptyState(
            icon: LucideIcons.store,
            title: 'This App Is Not Set Up',
            message:
                'No store is assigned to this app, so it cannot be used. '
                'Please contact support to install the correct version.',
          ),
        ),
      ),
    );
  }
}
