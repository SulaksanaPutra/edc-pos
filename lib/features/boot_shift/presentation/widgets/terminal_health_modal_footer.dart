import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';

class TerminalHealthModalFooter extends StatelessWidget {
  const TerminalHealthModalFooter({
    required this.isBusy,
    required this.onRunQuickCheck,
    required this.onDone,
    super.key,
  });

  final bool isBusy;
  final VoidCallback? onRunQuickCheck;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final quickCheckButton = SecondaryButton(
      label: 'Run Quick Check',
      leadingIcon: LucideIcons.refreshCw,
      isLoading: isBusy,
      isExpanded: true,
      onPressed: onRunQuickCheck,
    );
    final doneButton = PrimaryButton(label: 'Done', onPressed: onDone);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              quickCheckButton,
              const SizedBox(height: Spacing.sm),
              doneButton,
            ],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: quickCheckButton),
            const SizedBox(width: Spacing.md),
            Expanded(child: doneButton),
          ],
        );
      },
    );
  }
}
