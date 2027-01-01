import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/cart_addon_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/coupon_redeem_bar.dart';
import 'package:pos/features/register/presentation/widgets/coupon_redeem_modal.dart';
import 'package:pos/ports/coupon_port.dart';

final class CouponRedeemCapability implements CartAddonCapability {
  const CouponRedeemCapability({this.couponPort});

  final CouponPort? couponPort;

  @override
  String get id => 'coupon_redeem';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  bool isVisible(RegisterCapabilityContext context) => true;

  @override
  Widget buildAddon(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final cartBloc = context.read<CartBloc>();
        return CouponRedeemBar(
          appliedCoupon: state.appliedCoupon,
          subtotalMinor: state.subtotalMinor,
          discountMinor: state.discountMinor,
          onOpenModal: () => unawaited(
            CouponRedeemModal.show(
              context: context,
              cartBloc: cartBloc,
              couponPort: couponPort,
              terminalId: capabilityContext.terminalId,
            ),
          ),
          onRemove: () => cartBloc.add(const CartCouponRemoved()),
        );
      },
    );
  }
}
