import 'package:pos/core/copy/strings/scanner_strings.dart';

final class ScannerStringsId extends ScannerStrings {
  const ScannerStringsId();

  @override
  String get badgeTitle => 'Scan Badge Staf';

  @override
  String get overrideTitle => 'Scan QR Override Supervisor';

  @override
  String get skuTitle => 'Scan Barcode Item';

  @override
  String get receiptTitle => 'Scan QR Struk';

  @override
  String get badgeGuide => 'Arahkan QR badge staf ke dalam bingkai';

  @override
  String get overrideGuide => 'Arahkan QR override ke dalam bingkai';

  @override
  String get skuGuide => 'Arahkan barcode atau QR SKU ke dalam bingkai';

  @override
  String get receiptGuide => 'Arahkan QR struk ke dalam bingkai';

  @override
  String get badgeField => 'ID badge operator';

  @override
  String get overrideField => 'Kode override';

  @override
  String get skuField => 'SKU atau barcode';

  @override
  String get receiptField => 'Order ID atau RRN';

  @override
  String get badgeFallback => 'Ketik ID badge di bawah.';

  @override
  String get overrideFallback => 'Tempel kode override di bawah.';

  @override
  String get skuFallback => 'Ketik SKU atau barcode di bawah.';

  @override
  String get receiptFallback => 'Ketik Order ID atau RRN di bawah.';

  @override
  String get codeFallback => 'Ketik kode di bawah.';

  @override
  String get codeRequiredTitle => 'Kode belum diisi';

  @override
  String get codeRequiredMessage => 'Scan kode atau ketik manual dulu.';

  @override
  String get codeCaptured => 'Kode terbaca';

  @override
  String get receiptCaptured => 'Kode struk terbaca';

  @override
  String get badgeUnknownTitle => 'Badge tidak dikenali';

  @override
  String badgeUnknownMessage(String code) => 'Tidak ada operator aktif dengan kode "$code".';

  @override
  String get overrideRequiredTitle => 'Kode override belum diisi';

  @override
  String get overrideRequiredMessage => 'Scan atau tempel QR override dari supervisor.';

  @override
  String get overrideCaptured => 'Kode override terbaca';

  @override
  String get doneScanning => 'Selesai Scan';

  @override
  String get toggleFlashlight => 'Nyalakan/matikan senter';

  @override
  String get closeScanner => 'Tutup scanner';

  @override
  String get simulateScanLabel => 'Simulasi scan';

  @override
  String get simulateScan => 'Simulasi Scan';

  @override
  String get permissionTitle => 'Izin Kamera Diperlukan';

  @override
  String get unavailableTitle => 'Kamera Tidak Tersedia';

  @override
  String permissionMessage(String hint) => 'Izinkan akses kamera di pengaturan. $hint';
}
