import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:flutter/material.dart';

/// Light-Mode Screen 06 staging banner strip with horizontal scroll protection (TOK-08).
class ChaosStagingBannerStrip extends StatelessWidget {
  const ChaosStagingBannerStrip({required this.onBackToRegister, super.key});

  final VoidCallback onBackToRegister;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(120, 48),
              shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
              foregroundColor: AegisColors.onSurface,
            ),
            onPressed: onBackToRegister,
            child: const Text('← Register'),
          ),
        ],
      ),
    );
  }
}
