import 'package:pos/core/copy/strings/boot_shift_strings.dart';

final class BootShiftStringsEn extends BootShiftStrings {
  const BootShiftStringsEn();

  @override
  String get openShift => 'Open Shift';

  @override
  String get login => 'Login';

  @override
  String get openShiftSubtitle => 'Verify your profile and starting drawer float to begin.';

  @override
  String get operatorCaption => 'OPERATOR';

  @override
  String get scanBadge => 'Scan staff badge QR';

  @override
  String get continueAsGuest => 'Continue as Guest';

  @override
  String get continueAsReseller => 'Continue as Reseller';

  @override
  String get editFloat => 'Edit Opening Cash Float';

  @override
  String get floatCaption => 'OPENING CASH FLOAT';

  @override
  String get editFloatAmount => 'Edit opening cash float amount';

  @override
  String defaultFloat(String amount) => 'Default $amount';

  @override
  String get priorDrop => 'Prior Drop';

  @override
  String get floatInvalid => 'Enter an amount of zero or more.';

  @override
  String get floatField => 'Opening float';

  @override
  String get applyFloat => 'Apply Float';

  @override
  String get enterPasscode => 'Enter 6-Digit Passcode';

  @override
  String get enterPasscodeHint => 'Enter your passcode to open shift.';

  @override
  String get shuffle => 'Shuffle';

  @override
  String get shuffled => 'Shuffled';

  @override
  String get tampered => 'Security Violation: Tampered Device';

  @override
  String get tamperedMessage =>
      'The security check for this device or its SIM failed. This terminal is locked for protection.';

  @override
  String get clockSkewTitle => 'Clock Skew Exceeds Policy (>2.0s)';

  @override
  String clockSkewMessage(int drift) =>
      'Terminal clock drift is ${drift}ms. Resync server clock to unlock authentication.';

  @override
  String get resyncClock => 'Resync Server Clock';

  @override
  String get selectOperator => 'Select operator';

  @override
  String operatorNamed(String name, String role) => 'Operator $name, $role';

  @override
  String get closeOperatorList => 'Close operator list';

  @override
  String get roleStaff => 'Staff';

  @override
  String get roleSupervisor => 'Supervisor';

  @override
  String get roleGuest => 'Guest';

  @override
  String get roleReseller => 'Reseller';

  @override
  String get terminalHealth => 'Terminal Health';

  @override
  String get integrityAlert => 'Integrity Alert';

  @override
  String get edcOffline => 'EDC Offline';

  @override
  String get clockSkew => 'Clock Skew';

  @override
  String get paymentRecovery => 'Payment Recovery';

  @override
  String get printerFault => 'Printer Fault';

  @override
  String get coreChecks => 'Core Integrity Checks';

  @override
  String get deviceIntegrity => 'Device Integrity';

  @override
  String get simBinding => 'Hardware & SIM Binding';

  @override
  String get clockSync => 'Server Clock Sync';

  @override
  String get transactionJournal => 'Transaction Journal';

  @override
  String get verified => 'Verified';

  @override
  String get violation => 'Violation';

  @override
  String get attentionRequired => 'Attention Required';

  @override
  String get securityViolation => 'Security Violation';

  @override
  String get matched => 'Matched';

  @override
  String get mismatch => 'Mismatch';

  @override
  String get reverify => 'Re-verify Binding';

  @override
  String get skewOver => 'Skew > 2.0s';

  @override
  String get synced => 'Synced';

  @override
  String get clean => 'Clean';

  @override
  String unresolved(int count) => '$count unresolved';

  @override
  String get peripherals => 'Hardware Peripherals';

  @override
  String get edcTerminal => 'EDC Terminal';

  @override
  String get receiptPrinter => 'Receipt Printer';

  @override
  String get checking => 'Checking...';

  @override
  String get skewExceeds => 'Skew Exceeds 2.0s';

  @override
  String syncedWithin(String seconds) => 'Synced · +/-${seconds}s';

  @override
  String get cleanPending => 'Clean · 0 pending';

  @override
  String get securityCheckExpired => 'Security check expired';

  @override
  String securityCheckValid(int hours) =>
      'Security check valid for $hours ${hours == 1 ? 'hour' : 'hours'}';

  @override
  String modelChecking(String model) => '$model (Checking...)';

  @override
  String modelConnected(String model) => '$model (Connected)';

  @override
  String modelReconnecting(String model) => '$model (Reconnecting)';

  @override
  String get disconnected => 'Disconnected';

  @override
  String modelPaperOk(String model) => '$model (Paper OK)';

  @override
  String get edcConnectedModel => 'Connected EDC Terminal';

  @override
  String get edcOfflineModel => 'EDC Terminal Offline';

  @override
  String get runQuickCheck => 'Run Quick Check';

  @override
  String get databaseSync => 'Database & Realtime Sync';

  @override
  String get connectionType => 'Realtime Connection';

  @override
  String get syncStatus => 'Sync Status';

  @override
  String get live => 'Live';

  @override
  String autoCheck(int seconds) => 'Every ${seconds}s';

  @override
  String get offlineTransport => 'Offline';

  @override
  String get standby => 'Standby';

  @override
  String syncCompleted(int count) => '$count completed';

  @override
  String syncedCount(int count) => '$count synced';

  @override
  String get syncNow => 'Sync Now';

  @override
  String get resetData => 'Reset Local Data';

  @override
  String get resetDataMessage =>
      'This erases all shifts, orders, catalog items, and operators saved on this terminal, then downloads fresh data from the server. Continue?';

  @override
  String resetDone(int items, int operators) =>
      'Local data reset ($items items, $operators operators).';

  @override
  String get resetFailed => 'Local data reset failed. Existing data was kept.';

  @override
  String get resettingData => 'Resetting Local Data';

  @override
  String get stepSettings => 'Download Terminal Settings';

  @override
  String get stepOperators => 'Download Active Operators';

  @override
  String get stepCatalog => 'Download Product Catalog';

  @override
  String get stepSave => 'Save to This Terminal';

  @override
  String get provisioning => 'Terminal Provisioning & Sync';

  @override
  String get rowStorage => 'Secure Local Storage';

  @override
  String get rowSettings => 'Terminal Settings';

  @override
  String get rowOperators => 'Active Operators';

  @override
  String get rowCatalog => 'Product Catalog';

  @override
  String get retrySync => 'Retry Sync';

  @override
  String get continueOffline => 'Continue Offline';

  @override
  String get syncIdle => 'Preparing the terminal...';

  @override
  String get syncOpening => 'Opening local data...';

  @override
  String get syncSettings => 'Loading terminal settings...';

  @override
  String get syncOperators => 'Loading active operators...';

  @override
  String get syncCatalog => 'Loading product catalog...';

  @override
  String get syncSaving => 'Saving data to this terminal...';

  @override
  String syncDone(int items, int operators) => 'Synced $items items and $operators operators.';

  @override
  String offlineReady(int items) => 'Local data ready ($items items).';

  @override
  String get serverUnreachable => "Couldn't connect to the server.";

  @override
  String get connectionTimedOut => 'Connection Timed Out';

  @override
  String get syncUnavailable => 'Sync Unavailable';

  @override
  String get checkConnection =>
      'Check your internet connection and try again, or continue working offline.';

  @override
  String get terminalLocked => 'Terminal Locked';

  @override
  String get chooseUnlock => 'Choose how to unlock this register.';

  @override
  String get ownerUnlock => 'Owner Unlock';

  @override
  String get supervisorTakeover => 'Supervisor Takeover';

  @override
  String get takeoverMessage =>
      'Reassigns active shift operator and records an audit entry for this takeover.';

  @override
  String get unlockTerminal => 'Unlock Terminal';

  @override
  String get authorizeTakeover => 'Authorize Takeover';

  @override
  String get tooManyAttempts => 'Too Many Attempts';

  @override
  String get supervisorQrRequired => 'Supervisor QR required to unlock.';

  @override
  String supervisorQrRequiredFor(String terminal) =>
      'Supervisor QR required to unlock ($terminal).';

  @override
  String get waitForTimer => 'Try again when the timer ends.';

  @override
  String get wrongPinsWait => 'Too many wrong PINs. Try again in 5 minutes.';

  @override
  String lockoutRemaining(String time) => 'Lockout time remaining $time';

  @override
  String get overrideRejected => 'Override Rejected';

  @override
  String get scanOverrideQr => 'Scan Override QR';

  @override
  String get unresolvedPayment => 'Unresolved Payment Found';

  @override
  String get unresolvedPaymentMessage =>
      'A previous payment did not finish before shutdown. Check its status before opening a shift.';

  @override
  String get transactionAmount => 'Transaction Amount';

  @override
  String get cleared => 'Cleared';

  @override
  String get timestamp => 'Timestamp';

  @override
  String get notAvailable => 'N/A';

  @override
  String get internalReference => 'Internal Reference';

  @override
  String get terminalId => 'Terminal ID';

  @override
  String get inquiryDelayed => 'Inquiry Delayed';

  @override
  String get recoveryStatus => 'Recovery Status';

  @override
  String get checkingPayment => 'Checking Payment Status...';

  @override
  String get checkPaymentStatus => 'Check Payment Status';

  @override
  String get acknowledgeContinue => 'Acknowledge & Continue';

  @override
  String get exceptionBypass => 'Supervisor Exception Bypass';

  @override
  String exceptionBypassIn(int seconds) => 'Supervisor Exception Bypass (${seconds}s)';

  @override
  String get reasonCode => 'Reason Code';

  @override
  String get reasonDefective => 'Defective Product';

  @override
  String get reasonCancellation => 'Customer Cancellation';

  @override
  String get reasonDuplicate => 'Duplicate Charge';

  @override
  String get reasonFraud => 'Fraud Dispute';

  @override
  String get reasonVariance => 'EOD Variance Approved';

  @override
  String get reasonDeferred => 'Boot Recovery Deferred';

  @override
  String refundField(String amount) => 'Refund amount (Max $amount)';

  @override
  String get cardActivityTitle => 'Unusual Card Activity';

  @override
  String get cardActivityMessage =>
      'This card was used many times in a short period. Confirm you verified the customer and terminal activity.';

  @override
  String get cardActivityConfirm => 'I have checked this card activity';

  @override
  String get continueToPin => 'Continue to PIN';

  @override
  String get enterSupervisorPin => 'Enter Supervisor PIN';

  @override
  String get authorizeAction => 'Authorize Action';

  @override
  String get selfCheckoutNotReady => 'Terminal is not provisioned for self-checkout yet.';

  @override
  String get selfCheckoutFailed => 'Could not open self-checkout. Please try again.';
}
