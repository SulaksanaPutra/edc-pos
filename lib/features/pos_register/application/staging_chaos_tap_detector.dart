import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;

/// Compile-time flag gating staging-only Chaos trigger and entrypoints (`SEC-01`, `SEC-07`).
const bool kAegisEnableChaos = !kReleaseMode && bool.fromEnvironment('ENABLE_CHAOS');

/// Monotonic 5-tap-within-2000ms detector for the staging-only Chaos console (`#54`).
final class StagingChaosTapDetector {
  StagingChaosTapDetector({
    required DualClock clock,
    this.isChaosEnabled = kAegisEnableChaos,
    this.requiredTaps = 5,
    this.windowMs = 2000,
  }) : _clock = clock;

  final DualClock _clock;
  final bool isChaosEnabled;
  final int requiredTaps;
  final int windowMs;
  final List<int> _tapTimestampsMs = <int>[];

  /// Records a tap using [DualClock.monotonicMs] and returns `true` when the
  /// staging-only threshold is met within [windowMs].
  bool recordTap() {
    if (kReleaseMode || !isChaosEnabled) {
      return false;
    }
    final nowMs = _clock.monotonicMs;
    _tapTimestampsMs
      ..removeWhere((ts) => nowMs - ts > windowMs)
      ..add(nowMs);
    if (_tapTimestampsMs.length >= requiredTaps) {
      _tapTimestampsMs.clear();
      return true;
    }
    return false;
  }

  void reset() => _tapTimestampsMs.clear();
}
