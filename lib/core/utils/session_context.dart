import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/ports/wal_repository_port.dart';

@immutable
class SessionSnapshot extends Equatable {
  const SessionSnapshot({
    this.terminalConfig,
    this.activeShift,
    this.activeOperator,
    this.isHydrated = false,
    this.isZeroized = false,
  });

  final TerminalConfig? terminalConfig;
  final ShiftSession? activeShift;
  final Operator? activeOperator;
  final bool isHydrated;
  final bool isZeroized;

  bool get hasActiveShift => activeShift != null;

  String get storeName => terminalConfig?.storeName ?? '';
  String get branchCode => terminalConfig?.branchCode ?? '';
  String get registerLabel => terminalConfig?.registerLabel ?? '';
  String get terminalId => terminalConfig?.terminalId ?? '';
  String get operatorShortName => activeOperator?.shortName ?? '';

  SessionSnapshot copyWith({
    TerminalConfig? terminalConfig,
    ShiftSession? activeShift,
    Operator? activeOperator,
    bool? isHydrated,
    bool? isZeroized,
    bool clearTerminal = false,
    bool clearShift = false,
    bool clearOperator = false,
  }) {
    return SessionSnapshot(
      terminalConfig: clearTerminal ? null : (terminalConfig ?? this.terminalConfig),
      activeShift: clearShift ? null : (activeShift ?? this.activeShift),
      activeOperator: clearOperator ? null : (activeOperator ?? this.activeOperator),
      isHydrated: isHydrated ?? this.isHydrated,
      isZeroized: isZeroized ?? this.isZeroized,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    terminalConfig,
    activeShift,
    activeOperator,
    isHydrated,
    isZeroized,
  ];
}

class SessionContext extends ChangeNotifier {
  SessionContext({WalRepositoryPort? walRepository}) : _walRepository = walRepository;

  final WalRepositoryPort? _walRepository;
  SessionSnapshot _snapshot = const SessionSnapshot();
  int _generation = 0;

  SessionSnapshot get snapshot => _snapshot;
  TerminalConfig? get terminalConfig => _snapshot.terminalConfig;
  ShiftSession? get activeShift => _snapshot.activeShift;
  Operator? get activeOperator => _snapshot.activeOperator;
  bool get isHydrated => _snapshot.isHydrated;
  bool get isZeroized => _snapshot.isZeroized;

  Future<SessionSnapshot> hydrate() async {
    final walRepository = _walRepository;
    if (walRepository == null) {
      return _snapshot;
    }
    final startGeneration = _generation;
    final config = await walRepository.getTerminalConfig();
    if (_generation != startGeneration) {
      return _snapshot;
    }
    final shift = await walRepository.getActiveShift();
    if (_generation != startGeneration) {
      return _snapshot;
    }
    final operators = await walRepository.getActiveOperators();
    if (_generation != startGeneration) {
      return _snapshot;
    }

    Operator? matchedOperator;
    if (shift != null) {
      for (final op in operators) {
        if (op.id == shift.activeOperatorId) {
          matchedOperator = op;
          break;
        }
      }
    }

    _snapshot = SessionSnapshot(
      terminalConfig: config,
      activeShift: shift,
      activeOperator: matchedOperator,
      isHydrated: true,
    );
    notifyListeners();
    return _snapshot;
  }

  Future<void> refreshTerminalConfig() async {
    final startGeneration = _generation;
    final config = await _walRepository?.getTerminalConfig();
    if (_generation == startGeneration && config != null) {
      setTerminalConfig(config);
    }
  }

  void setTerminalConfig(TerminalConfig? config) {
    _snapshot = _snapshot.copyWith(
      terminalConfig: config,
      clearTerminal: config == null,
      isZeroized: false,
    );
    notifyListeners();
  }

  void setActiveShift(ShiftSession? shift) {
    _snapshot = _snapshot.copyWith(
      activeShift: shift,
      clearShift: shift == null,
      isZeroized: false,
    );
    notifyListeners();
  }

  void setActiveOperator(Operator? operator) {
    _snapshot = _snapshot.copyWith(
      activeOperator: operator,
      clearOperator: operator == null,
      isZeroized: false,
    );
    notifyListeners();
  }

  void clearActiveSession() {
    _snapshot = _snapshot.copyWith(clearShift: true, clearOperator: true);
    notifyListeners();
  }

  void zeroize() {
    _generation += 1;
    _snapshot = _snapshot.copyWith(
      clearTerminal: true,
      clearShift: true,
      clearOperator: true,
      isZeroized: true,
    );
    notifyListeners();
  }
}
