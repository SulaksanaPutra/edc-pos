/// Immutable discovered ESC/POS thermal printer descriptor (`#72`).
class PrinterDeviceInfo {
  const PrinterDeviceInfo({
    required this.id,
    required this.name,
    required this.isConnected,
    required this.hasPaper,
    this.isActive = false,
  });

  final String id;
  final String name;
  final bool isConnected;
  final bool hasPaper;
  final bool isActive;
}
