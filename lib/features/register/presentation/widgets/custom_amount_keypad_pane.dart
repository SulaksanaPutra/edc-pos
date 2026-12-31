import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_numeric_keypad.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/custom_amount_keypad_bloc.dart';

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

  void _handleClear(CustomAmountKeypadBloc bloc) {
    _noteController.clear();
    bloc.add(const CustomAmountCleared());
  }

  String _toTitleCase(String value) {
    return value
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  void _handleSubmit(BuildContext context, CustomAmountKeypadState state) {
    if (!state.canSubmit) {
      return;
    }
    final trimmedNote = state.note.trim();
    final itemName = trimmedNote.isEmpty
        ? context.strings.register.customItem
        : _toTitleCase(trimmedNote);
    context.read<CartBloc>().add(
      CartCustomItemAdded(name: itemName, unitPriceMinor: state.amountMinor),
    );
    _handleClear(context.read<CustomAmountKeypadBloc>());
    widget.onItemAdded?.call();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CustomAmountKeypadBloc, CustomAmountKeypadState>(
      builder: (context, state) {
        final bloc = context.read<CustomAmountKeypadBloc>();
        final addLabel = state.canSubmit
            ? context.strings.register.addAmount(IdrFormatter.format(state.amountMinor))
            : context.strings.register.addToOrder;

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: PosSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    PosInsetContainer(
                      hasBorder: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              context.strings.register.customAmountTitle,
                              style: PosTypography.labelMd,
                            ),
                          ),
                          const SizedBox(height: Spacing.xs),
                          PosCurrencyText(
                            key: const ValueKey<String>('custom-keypad-amount'),
                            amountMinor: state.amountMinor,
                            style: PosTypography.displayLg,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Spacing.sm),
                    PosTextField(
                      key: const ValueKey<String>('custom-keypad-note'),
                      controller: _noteController,
                      labelText: context.strings.register.customNote,
                      hintText: context.strings.register.customNoteHint,
                      onChanged: (value) => bloc.add(CustomAmountNoteChanged(value)),
                    ),
                    const SizedBox(height: Spacing.sm),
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
                            if (i > 0) const SizedBox(width: Spacing.xs),
                            PosFilterChip(
                              key: ValueKey<String>(
                                'custom-keypad-preset-${CustomAmountKeypadPane.additivePresetsMinor[i]}',
                              ),
                              label:
                                  '+${IdrFormatter.format(CustomAmountKeypadPane.additivePresetsMinor[i])}',
                              selected: false,
                              size: PosFilterChipSize.compact,
                              onSelected: (_) => bloc.add(
                                CustomAmountPresetAdded(
                                  CustomAmountKeypadPane.additivePresetsMinor[i],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: Spacing.md),
                    PosNumericKeypad(
                      mode: KeypadMode.currencyGrid,
                      onDigitPressed: (token) => bloc.add(CustomAmountDigitAppended(token)),
                      onBackspace: () => bloc.add(const CustomAmountBackspacePressed()),
                    ),
                    const SizedBox(height: Spacing.md),
                    Row(
                      children: <Widget>[
                        PosSecondaryButton(
                          key: const ValueKey<String>('custom-keypad-clear-btn'),
                          label: context.strings.common.clear,
                          onPressed: () => _handleClear(bloc),
                        ),
                        const SizedBox(width: Spacing.sm),
                        Expanded(
                          child: PosPrimaryButton(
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
