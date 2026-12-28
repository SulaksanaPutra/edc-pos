import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/docked_footer.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';

class PosBottomCartDock extends StatelessWidget {
  const PosBottomCartDock({required this.onReviewCart, this.isSelfCheckout = false, super.key});

  final VoidCallback onReviewCart;
  final bool isSelfCheckout;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final itemCount = state.totalQuantity;
        final itemLabel = itemCount == 1 ? '1 item' : '$itemCount items';

        return DockedFooter(
          key: const ValueKey<String>('pos-bottom-cart-dock'),
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      itemLabel,
                      style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                    ),
                    const SizedBox(height: Spacing.xs),
                    CurrencyText(amountMinor: state.totalMinor, style: PosTypography.titleMd),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.md),
              SizedBox(
                width: 156,
                child: PrimaryButton(
                  key: const ValueKey<String>('pos-review-cart-btn'),
                  label: isSelfCheckout ? 'View Basket & Pay' : 'Review Cart',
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
