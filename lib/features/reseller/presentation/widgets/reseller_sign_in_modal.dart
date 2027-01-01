import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sign_in_bloc.dart';
import 'package:pos/ports/reseller_account_port.dart';

class ResellerSignInModal extends StatelessWidget {
  const ResellerSignInModal({super.key});

  static Future<ResellerSession?> show(BuildContext context, ResellerAccountPort accounts) {
    return PosModalSheet.present<ResellerSession>(
      context: context,
      builder: (_) => BlocProvider<ResellerSignInBloc>(
        create: (_) => ResellerSignInBloc(accounts: accounts),
        child: const ResellerSignInModal(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final bloc = context.read<ResellerSignInBloc>();
    return BlocConsumer<ResellerSignInBloc, ResellerSignInState>(
      listenWhen: (previous, current) => previous.session == null && current.session != null,
      listener: (listenerContext, state) => Navigator.of(listenerContext).pop(state.session),
      builder: (modalContext, state) {
        return PosModalSheet(
          title: strings.signInTitle,
          onClose: () => Navigator.of(modalContext).pop(),
          footer: PosPrimaryButton(
            key: const ValueKey<String>('reseller-sign-in-submit'),
            label: strings.signIn,
            isEnabled: state.canSubmit,
            isLoading: state.isSubmitting,
            onPressed: () => bloc.add(const ResellerSignInSubmitted()),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PosTextField(
                key: const ValueKey<String>('reseller-code-input'),
                labelText: strings.codeLabel,
                hintText: strings.codeHint,
                enabled: !state.isSubmitting,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                onChanged: (code) => bloc.add(ResellerSignInCodeChanged(code)),
              ),
              SizedBox(height: Spacing.xl),
              Text(
                strings.pinLabel,
                textAlign: TextAlign.center,
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              SizedBox(height: Spacing.sm),
              Center(
                child: PosPinDots(
                  enteredLength: state.pin.length,
                  hasError: state.error != null,
                  errorMessage: context.strings.notices.maybeText(state.error),
                  shakeKey: state.failedAttempts,
                ),
              ),
              SizedBox(height: Spacing.xl),
              Center(
                child: PosNumericKeypad(
                  enabled: !state.isSubmitting,
                  onDigitPressed: (digit) {
                    FocusScope.of(modalContext).unfocus();
                    bloc.add(ResellerSignInPinDigitPressed(digit));
                  },
                  onBackspace: () => bloc.add(const ResellerSignInPinBackspacePressed()),
                  onClear: () => bloc.add(const ResellerSignInPinCleared()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
