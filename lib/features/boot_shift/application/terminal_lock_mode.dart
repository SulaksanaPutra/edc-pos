/// Unlock mode inside `TerminalLockModal`.
enum TerminalLockMode {
  /// Resume shift using the active shift owner's 6-digit PIN.
  ownerUnlock,

  /// Reassign `ShiftSession.activeOperatorId` via a supervisor's 6-digit PIN.
  supervisorTakeover,
}
