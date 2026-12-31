import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_closing.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals.dart';

class EndOfDayBanner extends StatelessWidget {
  const EndOfDayBanner({
    required this.totals,
    required this.closing,
    required this.openExceptionCount,
    required this.hasCloseFailed,
    super.key,
  });

  final EndOfDayTotals totals;
  final EndOfDayClosing? closing;
  final int openExceptionCount;
  final bool hasCloseFailed;

  (CalloutTone, String, String) _content(BuildContext context) {
    final copy = context.strings.supervisor;
    final currentClosing = closing;
    if (hasCloseFailed) {
      return (CalloutTone.critical, copy.closingFailed, copy.closingFailedMessage);
    }
    if (openExceptionCount > 0) {
      return (
        CalloutTone.critical,
        copy.closingBlocked,
        copy.resolveExceptionsFirst(openExceptionCount),
      );
    }
    if (totals.unfinishedPaymentCount > 0) {
      return (
        CalloutTone.critical,
        copy.closingBlocked,
        copy.finishPaymentsFirst(totals.unfinishedPaymentCount),
      );
    }
    if (totals.heldOrderCount > 0) {
      return (
        CalloutTone.warning,
        copy.closingBlocked,
        copy.resolveHeldOrdersFirst(totals.heldOrderCount),
      );
    }
    if (!totals.hasAllSources) {
      return (CalloutTone.warning, copy.totalsUnavailable, copy.totalsUnavailableMessage);
    }
    if (currentClosing == null) {
      return (CalloutTone.info, copy.countCashFirst, copy.countCashFirstMessage);
    }
    return currentClosing.needsApproval
        ? (CalloutTone.warning, copy.totalsMismatch, copy.totalsMismatchMessage)
        : (CalloutTone.success, copy.totalsMatch, copy.totalsMatchMessage);
  }

  @override
  Widget build(BuildContext context) {
    final (tone, title, message) = _content(context);
    return PosCalloutBanner(
      key: const ValueKey<String>('eod-reconciliation-banner'),
      tone: tone,
      title: title,
      message: message,
      isLiveRegion: true,
    );
  }
}
