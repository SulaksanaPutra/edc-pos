import 'package:pos/core/copy/strings/scanner_strings.dart';

final class ScannerStringsEn extends ScannerStrings {
  const ScannerStringsEn();

  @override
  String get badgeTitle => 'Scan Staff Badge';

  @override
  String get overrideTitle => 'Scan Supervisor Override QR';

  @override
  String get skuTitle => 'Scan Item Barcode';

  @override
  String get receiptTitle => 'Scan Receipt QR';

  @override
  String get badgeGuide => 'Align staff badge QR inside frame';

  @override
  String get overrideGuide => 'Align signed override QR inside frame';

  @override
  String get skuGuide => 'Align 1D barcode or SKU QR inside frame';

  @override
  String get receiptGuide => 'Align receipt QR inside frame';

  @override
  String get badgeField => 'Operator badge ID';

  @override
  String get overrideField => 'Override token payload';

  @override
  String get skuField => 'SKU or barcode';

  @override
  String get receiptField => 'Order ID or RRN';

  @override
  String get badgeFallback => 'Enter the badge ID manually below.';

  @override
  String get overrideFallback => 'Paste the override token manually below.';

  @override
  String get skuFallback => 'Enter the SKU or barcode manually below.';

  @override
  String get receiptFallback => 'Enter the Order ID or RRN manually below.';

  @override
  String get codeFallback => 'Enter the code manually below.';

  @override
  String get codeRequiredTitle => 'Code required';

  @override
  String get codeRequiredMessage => 'Scan a code or enter a value manually before submitting.';

  @override
  String get codeCaptured => 'Code captured';

  @override
  String get receiptCaptured => 'Receipt code captured';

  @override
  String get badgeUnknownTitle => 'Badge not recognized';

  @override
  String badgeUnknownMessage(String code) => 'No active operator matches "$code".';

  @override
  String get overrideRequiredTitle => 'Override payload required';

  @override
  String get overrideRequiredMessage => 'Scan or paste a signed supervisor override QR payload.';

  @override
  String get overrideCaptured => 'Override payload captured';

  @override
  String get doneScanning => 'Done Scanning';

  @override
  String get toggleFlashlight => 'Toggle flashlight';

  @override
  String get closeScanner => 'Close scanner';

  @override
  String get simulateScanLabel => 'Simulate scan';

  @override
  String get simulateScan => 'Simulate Scan';

  @override
  String get permissionTitle => 'Camera Permission Needed';

  @override
  String get unavailableTitle => 'Camera Unavailable';

  @override
  String permissionMessage(String hint) => 'Allow camera access in settings. $hint';
}
