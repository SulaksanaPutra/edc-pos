import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/bloc/coupon_redeem_bloc.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:qr_flutter/qr_flutter.dart';

class CouponRedeemModal extends StatefulWidget {
  const CouponRedeemModal({super.key, this.onClose});

  final VoidCallback? onClose;

  static Future<void> show({
    required BuildContext context,
    required CartBloc cartBloc,
    required String terminalId,
    CouponPort? couponPort,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => MultiBlocProvider(
        providers: [
          BlocProvider<CartBloc>.value(value: cartBloc),
          BlocProvider<CouponRedeemBloc>(
            create: (_) =>
                CouponRedeemBloc(couponPort: couponPort, terminalId: terminalId)
                  ..add(const CouponRedeemSessionStarted()),
          ),
        ],
        child: Center(
          child: CouponRedeemModal(onClose: () => Navigator.of(dialogContext).maybePop()),
        ),
      ),
    );
  }

  @override
  State<CouponRedeemModal> createState() => _CouponRedeemModalState();
}

class _CouponRedeemModalState extends State<CouponRedeemModal> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submitCode(String rawCode) {
    final trimmed = rawCode.trim().toUpperCase();
    _codeController.text = trimmed;
    context.read<CartBloc>().add(CartCouponRedeemed(trimmed));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CouponRedeemBloc, CouponRedeemState>(
          listenWhen: (previous, current) =>
              current.scannedCode != null && current.scanCount != previous.scanCount,
          listener: (context, state) {
            final code = state.scannedCode;
            if (code != null && code.isNotEmpty) {
              _submitCode(code);
            }
          },
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (previous, current) =>
              current.appliedCoupon != null && current.appliedCoupon != previous.appliedCoupon,
          listener: (context, state) {
            final onClose = widget.onClose;
            if (onClose != null) {
              onClose();
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (previous, current) =>
              previous.isApplyingCoupon &&
              !current.isApplyingCoupon &&
              current.couponErrorMessage != null &&
              current.appliedCoupon == null,
          listener: (context, state) {
            final redeemBloc = context.read<CouponRedeemBloc>();
            if (redeemBloc.state.scannedCode != null) {
              redeemBloc.add(const CouponRedeemSessionStarted());
            }
          },
        ),
      ],
      child: PosModalSheet(
        maxWidth: 500,
        title: context.strings.register.applyCoupon,
        onClose: widget.onClose,
        child: BlocBuilder<CouponRedeemBloc, CouponRedeemState>(
          builder: (context, redeemState) {
            final session = redeemState.session;
            final showQrSection = session != null || redeemState.isCreatingSession;

            return BlocBuilder<CartBloc, CartState>(
              builder: (context, cartState) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (showQrSection) ...<Widget>[
                      PosInsetContainer(
                        key: const ValueKey<String>('coupon-pos-qr-card'),
                        hasBorder: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            PosSmoothStepSwitcher(
                              animateSize: false,
                              slide: false,
                              crossfade: true,
                              child: session != null && !redeemState.isCreatingSession
                                  ? DecoratedBox(
                                      key: const ValueKey<String>('coupon-qr-ready'),
                                      decoration: const BoxDecoration(
                                        color: PosColors.surface,
                                        borderRadius: Radii.cardRadius,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(Spacing.sm),
                                        child: QrImageView(
                                          key: const ValueKey<String>('coupon-session-qr-code'),
                                          data: session.qrPayload,
                                          size: 164,
                                          backgroundColor: PosColors.surface,
                                          eyeStyle: const QrEyeStyle(
                                            eyeShape: QrEyeShape.square,
                                            color: PosColors.onSurface,
                                          ),
                                          dataModuleStyle: const QrDataModuleStyle(
                                            dataModuleShape: QrDataModuleShape.square,
                                            color: PosColors.onSurface,
                                          ),
                                        ),
                                      ),
                                    )
                                  : const SizedBox(
                                      key: ValueKey<String>('coupon-qr-loading'),
                                      height: 164,
                                      child: Center(child: CircularProgressIndicator()),
                                    ),
                            ),
                            const SizedBox(height: Spacing.sm),
                            Text(
                              context.strings.register.couponScanHint,
                              style: PosTypography.bodyMd.copyWith(
                                color: PosColors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                    ],
                    if (cartState.couponErrorMessage case final Notice notice) ...<Widget>[
                      PosCalloutBanner(
                        key: const ValueKey<String>('coupon-redeem-error-banner'),
                        tone: CalloutTone.warning,
                        title: context.strings.register.couponNotApplied,
                        message: context.strings.notices.text(notice),
                        isLiveRegion: true,
                      ),
                      const SizedBox(height: Spacing.md),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: PosTextField(
                            key: const ValueKey<String>('cart-coupon-input'),
                            controller: _codeController,
                            labelText: showQrSection
                                ? context.strings.register.orEnterCoupon
                                : context.strings.register.couponCode,
                            hintText: context.strings.register.couponHint,
                            isMonospace: true,
                            enabled: !cartState.isApplyingCoupon,
                            textInputAction: TextInputAction.done,
                            onSubmitted: _submitCode,
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        SizedBox(
                          width: 112,
                          child: PosPrimaryButton(
                            key: const ValueKey<String>('cart-coupon-apply-btn'),
                            label: context.strings.common.apply,
                            isLoading: cartState.isApplyingCoupon,
                            enableTapGuard: false,
                            onPressed: cartState.isApplyingCoupon
                                ? null
                                : () => _submitCode(_codeController.text),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Spacing.md),
                    Row(
                      children: <Widget>[
                        if (showQrSection) ...<Widget>[
                          Expanded(
                            child: PosSecondaryButton(
                              key: const ValueKey<String>('coupon-refresh-qr-btn'),
                              label: context.strings.register.refreshQr,
                              leadingIcon: LucideIcons.refreshCw,
                              onPressed: redeemState.isCreatingSession
                                  ? null
                                  : () => context.read<CouponRedeemBloc>().add(
                                      const CouponRedeemSessionStarted(),
                                    ),
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                        ],
                        Expanded(
                          child: PosSecondaryButton(
                            key: const ValueKey<String>('coupon-close-btn'),
                            label: context.strings.common.cancel,
                            onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
