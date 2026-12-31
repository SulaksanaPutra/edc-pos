import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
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
      home: Scaffold(
        backgroundColor: PosColors.surface,
        body: SafeArea(
          child: PosEmptyState(
            icon: LucideIcons.store,
            title: PosStrings.english.common.appNotSetUpTitle,
            message: PosStrings.english.common.appNotSetUpMessage,
          ),
        ),
      ),
    );
  }
}
