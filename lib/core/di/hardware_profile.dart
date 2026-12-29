enum HardwareProfile {
  externalEdc(
    wireValue: 'external_edc',
    displayLabel: 'Tablet + External EDC',
    receiptWidthChars: 48,
    hasBuiltInPrinter: false,
  ),
  allInOneEdc(
    wireValue: 'all_in_one_edc',
    displayLabel: 'All-in-One EDC',
    receiptWidthChars: 32,
    hasBuiltInPrinter: true,
  );

  const HardwareProfile({
    required this.wireValue,
    required this.displayLabel,
    required this.receiptWidthChars,
    required this.hasBuiltInPrinter,
  });

  final String wireValue;
  final String displayLabel;
  final int receiptWidthChars;
  final bool hasBuiltInPrinter;

  bool get isAllInOne => this == HardwareProfile.allInOneEdc;

  static HardwareProfile fromEnvironment() {
    const raw = String.fromEnvironment('HARDWARE_PROFILE', defaultValue: 'external_edc');
    return fromString(raw);
  }

  static HardwareProfile fromString(String raw) {
    final normalized = raw.trim().toLowerCase().replaceAll('-', '_');
    return switch (normalized) {
      'all_in_one_edc' || 'all_in_one' || 'allinone' || 'edc' => HardwareProfile.allInOneEdc,
      'external_edc' || 'external' || 'tablet' || '' => HardwareProfile.externalEdc,
      _ => HardwareProfile.externalEdc,
    };
  }
}
