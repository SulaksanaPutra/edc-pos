import 'package:flutter/material.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';

class ChaosStagingBannerStrip extends StatelessWidget {
  const ChaosStagingBannerStrip({required this.onBackToRegister, super.key});

  final VoidCallback onBackToRegister;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[SecondaryButton(label: '← Register', onPressed: onBackToRegister)],
      ),
    );
  }
}
