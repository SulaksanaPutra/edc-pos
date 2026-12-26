import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sticky 64dp+ handheld Bottom Cart Dock for Screen 02A (`< 900dp`, `#44`).
class PosBottomCartDock extends StatelessWidget {
  const PosBottomCartDock({required this.onReviewCart, super.key});

  final VoidCallback onReviewCart;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final itemCount = state.totalQuantity;
        final itemLabel = itemCount == 1 ? '1 item' : '$itemCount items';

        return Container(
          key: const ValueKey<String>('pos-bottom-cart-dock'),
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(
            horizontal: AegisSpacing.md,
            vertical: AegisSpacing.sm,
          ),
          decoration: const BoxDecoration(
            color: AegisColors.surfaceContainer,
            border: Border(top: BorderSide(color: AegisColors.outlineVariant)),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      itemLabel,
                      style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    AegisCurrencyText(
                      amountMinor: state.totalMinor,
                      style: AegisTypography.titleMd,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AegisSpacing.md),
              SizedBox(
                width: 156,
                child: AegisPrimaryButton(
                  key: const ValueKey<String>('pos-review-cart-btn'),
                  label: 'Review Cart',
                  enableTapGuard: false,
                  onPressed: onReviewCart,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
