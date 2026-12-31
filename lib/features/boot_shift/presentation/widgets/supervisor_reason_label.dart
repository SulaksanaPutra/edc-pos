import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

String supervisorReasonLabel(BootShiftStrings strings, StructuredReasonCode code) {
  return switch (code) {
    StructuredReasonCode.defectiveProduct => strings.reasonDefective,
    StructuredReasonCode.customerCancellation => strings.reasonCancellation,
    StructuredReasonCode.duplicateCharge => strings.reasonDuplicate,
    StructuredReasonCode.fraudDispute => strings.reasonFraud,
    StructuredReasonCode.eodVarianceApproved => strings.reasonVariance,
    StructuredReasonCode.bootRecoveryDeferred => strings.reasonDeferred,
  };
}
