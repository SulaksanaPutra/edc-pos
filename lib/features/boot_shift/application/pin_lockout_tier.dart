/// ADR-0004 unified monotonic PIN lockout ladder tiers shared across 01A,
/// SupervisorElevationModal, and TerminalLockModal.
enum PinLockoutTier {
  /// Zero consecutive failures; PIN entry unrestricted.
  unlocked,

  /// Consecutive failures 1-3: inline warning beneath AegisPinDots, keypad active.
  inlineWarning,

  /// Consecutive failure 4: 30-second monotonic cooldown (`00:30`), keypad disabled.
  cooldown30s,

  /// Consecutive failures 5-7: 5-minute monotonic lockout (`05:00`), 01D card shown.
  lockout5m,

  /// Consecutive failure 8+: permanent Hard Lockdown until signed Supervisor Override QR.
  hardLockdown,
}
