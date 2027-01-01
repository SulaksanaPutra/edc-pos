import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_bloc.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_payment_plan_field.dart';

class ResellerBookingFormModal extends StatefulWidget {
  const ResellerBookingFormModal({super.key});

  static Future<void> show(BuildContext context, ResellerBookingFormBloc bloc) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (_) => BlocProvider<ResellerBookingFormBloc>.value(
        value: bloc,
        child: const ResellerBookingFormModal(),
      ),
    );
  }

  @override
  State<ResellerBookingFormModal> createState() => _ResellerBookingFormModalState();
}

class _ResellerBookingFormModalState extends State<ResellerBookingFormModal> {
  static const int _bookableDays = 90;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final draft = context.read<ResellerBookingFormBloc>().state.draft;
    _nameController.text = draft.guestName;
    _noteController.text = draft.note;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<PosSelectOption<DateTime>> _dayOptions(BuildContext context, ResellerBookingFormBloc bloc) {
    final today = bloc.today;
    final strings = context.strings.reseller;
    return <PosSelectOption<DateTime>>[
      for (var offset = bloc.hasTimesToday ? 0 : 1; offset < _bookableDays; offset++)
        PosSelectOption<DateTime>(
          value: DateTime(today.year, today.month, today.day + offset),
          label: DateTimeFormatter.formatDate(
            DateTime(today.year, today.month, today.day + offset),
            language: context.strings.language,
          ),
          subtitle: offset == 0
              ? strings.today
              : offset == 1
              ? strings.tomorrow
              : null,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final bloc = context.read<ResellerBookingFormBloc>();
    return BlocConsumer<ResellerBookingFormBloc, ResellerBookingFormState>(
      listenWhen: (previous, current) => !previous.isConfirmed && current.isConfirmed,
      listener: (listenerContext, _) => Navigator.of(listenerContext).pop(),
      builder: (modalContext, state) {
        final draft = state.draft;
        final errorNotice = state.errorNotice;
        return PosModalSheet(
          title: strings.bookingTitle,
          onClose: () {
            if (!state.isCreating) {
              Navigator.of(modalContext).pop();
            }
          },
          footer: PosPrimaryButton(
            key: const ValueKey<String>('reseller-booking-continue'),
            label: draft.paymentPlan == ResellerPaymentPlan.atCheckIn
                ? strings.createBooking
                : strings.continueToPayment,
            isLoading: state.isCreating,
            isEnabled: state.canContinue,
            onPressed: () => bloc.add(const ResellerBookingFormSubmitted()),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              PosTextField(
                key: const ValueKey<String>('reseller-booking-name'),
                controller: _nameController,
                labelText: strings.customerName,
                enabled: !state.isCreating,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                textCapitalization: TextCapitalization.words,
                onChanged: (name) => bloc.add(ResellerBookingFormNameChanged(name)),
              ),
              SizedBox(height: Spacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: PosSelectField<DateTime>(
                      key: const ValueKey<String>('reseller-booking-day'),
                      labelText: strings.date,
                      placeholder: strings.selectDate,
                      options: _dayOptions(context, bloc),
                      value: draft.day,
                      onChanged: (day) => bloc.add(ResellerBookingFormDaySelected(day)),
                    ),
                  ),
                  SizedBox(width: Spacing.sm),
                  Expanded(
                    flex: 2,
                    child: PosSelectField<int>(
                      key: const ValueKey<String>('reseller-booking-time'),
                      labelText: strings.time,
                      placeholder: strings.selectTime,
                      options: <PosSelectOption<int>>[
                        for (final minutes in bloc.openMinutes)
                          PosSelectOption<int>(
                            value: minutes,
                            label: DateTimeFormatter.formatMinuteOfDay(minutes),
                          ),
                      ],
                      value: draft.minuteOfDay,
                      onChanged: (minutes) => bloc.add(ResellerBookingFormTimeSelected(minutes)),
                    ),
                  ),
                ],
              ),
              if (state.isTimePast) ...<Widget>[
                SizedBox(height: Spacing.sm),
                PosCalloutBanner(
                  key: const ValueKey<String>('reseller-booking-time-past'),
                  tone: CalloutTone.critical,
                  title: strings.timePast,
                  isLiveRegion: true,
                ),
              ],
              SizedBox(height: Spacing.md),
              PosTextField(
                key: const ValueKey<String>('reseller-booking-note'),
                controller: _noteController,
                labelText: strings.optionalNote,
                enabled: !state.isCreating,
                hintText: strings.noteHint,
                textInputAction: TextInputAction.done,
                onChanged: (note) => bloc.add(ResellerBookingFormNoteChanged(note)),
              ),
              SizedBox(height: Spacing.md),
              ResellerPaymentPlanField(
                total: bloc.totalMinor,
                draft: draft,
                canPayLater: bloc.canPayLater,
                enabled: !state.isCreating,
                onPlanSelected: (plan) => bloc.add(ResellerBookingFormPlanSelected(plan)),
                onPartAmountChanged: (amount) =>
                    bloc.add(ResellerBookingFormPartAmountChanged(amount)),
              ),
              if (errorNotice != null) ...<Widget>[
                SizedBox(height: Spacing.sm),
                PosCalloutBanner(
                  key: const ValueKey<String>('reseller-booking-not-saved'),
                  tone: CalloutTone.critical,
                  title: context.strings.notices.text(errorNotice),
                  isLiveRegion: true,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
