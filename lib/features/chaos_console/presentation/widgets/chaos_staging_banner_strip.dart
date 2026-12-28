import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';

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
              shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
              foregroundColor: PosColors.onSurface,
            ),
            onPressed: onBackToRegister,
            child: const Text('← Register'),
          ),
        ],
      ),
    );
  }
}
