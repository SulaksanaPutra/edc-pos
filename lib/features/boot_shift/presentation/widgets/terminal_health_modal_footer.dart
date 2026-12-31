import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';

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
    final quickCheckButton = PosSecondaryButton(
      label: context.strings.bootShift.runQuickCheck,
      leadingIcon: LucideIcons.refreshCw,
      isLoading: isBusy,
      isExpanded: true,
      onPressed: onRunQuickCheck,
    );
    final doneButton = PosPrimaryButton(label: context.strings.common.done, onPressed: onDone);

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
