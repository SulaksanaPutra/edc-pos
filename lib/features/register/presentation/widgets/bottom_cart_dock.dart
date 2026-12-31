import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_docked_footer.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

class BottomCartDock extends StatelessWidget {
  const BottomCartDock({required this.onReviewCart, required this.buttonLabel, super.key});

  final VoidCallback onReviewCart;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final itemCount = state.totalQuantity;
        final itemLabel = context.strings.register.itemCount(itemCount);

        return PosDockedFooter(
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
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PosCurrencyText(
                        amountMinor: state.totalMinor,
                        style: PosTypography.titleMd,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.md),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 156),
                child: PosPrimaryButton(
                  key: const ValueKey<String>('pos-review-cart-btn'),
                  label: buttonLabel,
                  isExpanded: false,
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
