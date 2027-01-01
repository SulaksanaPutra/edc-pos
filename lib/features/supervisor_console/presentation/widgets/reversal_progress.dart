import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';

class ReversalProgress extends StatelessWidget {
  const ReversalProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.supervisor;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(height: Spacing.md),
        const CircularProgressIndicator(),
        SizedBox(height: Spacing.lg),
        Text(strings.returningMoney, style: PosTypography.titleMd),
        SizedBox(height: Spacing.xs),
        Text(
          strings.returningMoneyMessage,
          textAlign: TextAlign.center,
          style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
        ),
        SizedBox(height: Spacing.md),
      ],
    );
  }
}
