import 'package:equatable/equatable.dart';
import 'package:pos/features/chaos_console/application/chaos_sandbox_reset_result.dart';

final class ChaosFullRegistryState extends Equatable {
  const ChaosFullRegistryState({
    this.armedFaults = const <String>{},
    this.ledgerHeadSequence = 0,
    this.lastClearedCount = 0,
    this.lastResetResult,
  });

  final Set<String> armedFaults;
  final int ledgerHeadSequence;
  final int lastClearedCount;
  final ChaosSandboxResetResult? lastResetResult;

  ChaosFullRegistryState copyWith({
    Set<String>? armedFaults,
    int? ledgerHeadSequence,
    int? lastClearedCount,
    ChaosSandboxResetResult? lastResetResult,
    bool clearResetResult = false,
  }) {
    return ChaosFullRegistryState(
      armedFaults: armedFaults ?? this.armedFaults,
      ledgerHeadSequence: ledgerHeadSequence ?? this.ledgerHeadSequence,
      lastClearedCount: lastClearedCount ?? this.lastClearedCount,
      lastResetResult: clearResetResult ? null : (lastResetResult ?? this.lastResetResult),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    armedFaults,
    ledgerHeadSequence,
    lastClearedCount,
    lastResetResult,
  ];
}
