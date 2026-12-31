import 'dart:async';

import 'package:flutter/services.dart';

abstract final class PosHaptics {
  static void tap() {
    unawaited(HapticFeedback.selectionClick());
  }

  static void medium() {
    unawaited(HapticFeedback.mediumImpact());
  }

  static void success() {
    unawaited(HapticFeedback.heavyImpact());
  }

  static void error() {
    unawaited(HapticFeedback.vibrate());
  }
}
