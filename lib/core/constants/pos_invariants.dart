abstract final class PosInvariants {
  static const int basisPointsScale = 10000;
  static const int ppnTaxBasisPoints = 1100;
  static const int memberDiscountBasisPoints = 1000;
  static const int edcCardMdrBasisPoints = 150;
  static const int qrisMdrBasisPoints = 70;
  static const int cashMdrBasisPoints = 0;

  static const int cashRoundingStepMinor = 50;
  static const int maxCashRoundingAbsMinor = 25;

  static const int offlineMaxQueuedCount = 10;
  static const int offlineMaxSingleTicketMinor = 500000;
  static const int offlineMaxCumulativeExposureMinor = 2000000;
  static const int offlineQueueTtlMs = 14400000;
  static const int offlineMaxCardAttemptsPerHour = 2;
  static const int offlineCardVelocityWindowMs = 3600000;

  static const int chargeVelocityMaxAttempts = 3;
  static const int chargeVelocityWindowMs = 60000;
  static const int refundVelocityMaxAttempts = 2;
  static const int refundVelocityWindowMs = 3600000;

  static const int pinLength = 6;
  static const int pinInlineWarningMaxFailures = 3;
  static const int pinShortCooldownFailureThreshold = 4;
  static const int pinShortCooldownMs = 30000;
  static const int pinLongLockoutMinFailures = 5;
  static const int pinLongLockoutMaxFailures = 7;
  static const int pinLongLockoutMs = 300000;
  static const int pinHardLockdownThreshold = 8;

  static const int qrisTtlMs = 300000;
  static const int qrisLateWebhookGraceMs = 60000;
  static const int volatileHoldLeaseTtlMs = 180000;
  static const int bootRecoveryBypassUnlockMs = 15000;
  static const int maxWallClockSkewMs = 2000;
  static const int singleFlightDebounceMs = 750;
  static const List<int> timeoutBackoffDelaysMs = <int>[2000, 4000, 8000, 16000];

  static const int defaultOpeningFloatMinor = 1500000;
}
