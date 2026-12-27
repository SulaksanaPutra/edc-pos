import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/custom_amount_keypad_cubit.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/custom_amount_keypad_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 02E Custom Amount Keypad workspace (`#48`).
class CustomAmountKeypadPane extends StatefulWidget {
  const CustomAmountKeypadPane({super.key, this.onItemAdded});

  static const List<int> additivePresetsMinor = <int>[5000, 10000, 25000, 50000];

  final VoidCallback? onItemAdded;

  @override
  State<CustomAmountKeypadPane> createState() => _CustomAmountKeypadPaneState();
}

class _CustomAmountKeypadPaneState extends State<CustomAmountKeypadPane> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _handleClear(CustomAmountKeypadCubit cubit) {
    _noteController.clear();
    cubit.clear();
  }

  void _handleSubmit(BuildContext context, CustomAmountKeypadState state) {
    if (!state.canSubmit) {
      return;
    }
    final trimmedNote = state.note.trim();
    context.read<CartBloc>().add(
      CartCustomItemAdded(
        name: trimmedNote.isEmpty ? 'Custom Item' : trimmedNote,
        unitPriceMinor: state.amountMinor,
        customNote: trimmedNote.isEmpty ? null : trimmedNote,
      ),
    );
    _handleClear(context.read<CustomAmountKeypadCubit>());
    widget.onItemAdded?.call();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CustomAmountKeypadCubit, CustomAmountKeypadState>(
      builder: (context, state) {
        final cubit = context.read<CustomAmountKeypadCubit>();
        final addLabel = state.canSubmit
            ? 'Add ${IdrFormatter.format(state.amountMinor)} to Order'
            : 'Add to Order';

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AegisSpacing.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: AegisSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    AegisInsetContainer(
                      hasBorder: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Custom Item Amount (IDR)', style: AegisTypography.labelMd),
                          ),
                          const SizedBox(height: AegisSpacing.xs),
                          AegisCurrencyText(
                            key: const ValueKey<String>('custom-keypad-amount'),
                            amountMinor: state.amountMinor,
                            style: AegisTypography.displayLg,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.sm),
                    TextField(
                      key: const ValueKey<String>('custom-keypad-note'),
                      controller: _noteController,
                      scrollPadding: const EdgeInsets.only(bottom: 96),
                      onChanged: cubit.setNote,
                      decoration: const InputDecoration(
                        labelText: 'Custom item note (optional)',
                        hintText: 'e.g., Catering Deposit',
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.sm),
                    SingleChildScrollView(
                      key: const ValueKey<String>('custom-keypad-presets-scroll'),
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          for (
                            var i = 0;
                            i < CustomAmountKeypadPane.additivePresetsMinor.length;
                            i++
                          ) ...<Widget>[
                            if (i > 0) const SizedBox(width: AegisSpacing.xs),
                            AegisFilterChip(
                              key: ValueKey<String>(
                                'custom-keypad-preset-${CustomAmountKeypadPane.additivePresetsMinor[i]}',
                              ),
                              label:
                                  '+${IdrFormatter.format(CustomAmountKeypadPane.additivePresetsMinor[i])}',
                              selected: false,
                              size: AegisFilterChipSize.compact,
                              onSelected: (_) => cubit.addPreset(
                                CustomAmountKeypadPane.additivePresetsMinor[i],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.md),
                    AegisNumericKeypad(
                      mode: AegisKeypadMode.currencyGrid,
                      onDigitPressed: cubit.appendDigit,
                      onBackspace: cubit.backspace,
                    ),
                    const SizedBox(height: AegisSpacing.md),
                    Row(
                      children: <Widget>[
                        AegisSecondaryButton(
                          key: const ValueKey<String>('custom-keypad-clear-btn'),
                          label: 'Clear',
                          onPressed: () => _handleClear(cubit),
                        ),
                        const SizedBox(width: AegisSpacing.sm),
                        Expanded(
                          child: AegisPrimaryButton(
                            key: const ValueKey<String>('custom-keypad-add-btn'),
                            label: addLabel,
                            isEnabled: state.canSubmit,
                            enableTapGuard: false,
                            onPressed: state.canSubmit ? () => _handleSubmit(context, state) : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
