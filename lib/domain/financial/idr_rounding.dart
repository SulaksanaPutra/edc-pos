import 'package:aegistill_mpos/domain/financial/pos_invariants.dart';

/// Pure-Dart integer rounding and Hare-Niemeyer allocation engines.
abstract final class IdrRounding {
  static final BigInt _bpsScale = BigInt.from(PosInvariants.basisPointsScale);
  static final BigInt _halfBpsScale = _bpsScale ~/ BigInt.two;
  static const int _cashStep = PosInvariants.cashRoundingStepMinor;
  static const int _halfCashStep = _cashStep ~/ 2;

  /// Computes `amountMinor * basisPoints / 10000` using Banker's Rounding
  /// (round-half-to-even) with exact integer arithmetic.
  static int applyBasisPoints(int amountMinor, int basisPoints) {
    if (amountMinor == 0 || basisPoints == 0) {
      return 0;
    }
    final isNegative = (amountMinor < 0) != (basisPoints < 0);
    final numerator = BigInt.from(amountMinor).abs() * BigInt.from(basisPoints).abs();
    final quotient = numerator ~/ _bpsScale;
    final remainder = numerator % _bpsScale;

    final BigInt roundedAbs;
    if (remainder > _halfBpsScale) {
      roundedAbs = quotient + BigInt.one;
    } else if (remainder < _halfBpsScale) {
      roundedAbs = quotient;
    } else {
      roundedAbs = quotient.isEven ? quotient : quotient + BigInt.one;
    }

    final signed = isNegative ? -roundedAbs : roundedAbs;
    return signed.toInt();
  }

  /// Rounds [amountMinor] to the nearest Rp 50 multiple using half-to-even.
  static int roundToNearest50HalfEven(int amountMinor) {
    if (amountMinor == 0) {
      return 0;
    }
    final isNegative = amountMinor < 0;
    final absAmount = amountMinor.abs();
    final quotient = absAmount ~/ _cashStep;
    final remainder = absAmount % _cashStep;

    final int roundedQuotient;
    if (remainder > _halfCashStep) {
      roundedQuotient = quotient + 1;
    } else if (remainder < _halfCashStep) {
      roundedQuotient = quotient;
    } else {
      roundedQuotient = quotient.isEven ? quotient : quotient + 1;
    }

    final roundedAbs = roundedQuotient * _cashStep;
    return isNegative ? -roundedAbs : roundedAbs;
  }

  /// Returns signed cash rounding delta strictly within `[-25, +25]`.
  static int cashRoundingDelta(int preRoundingTotalMinor) {
    return roundToNearest50HalfEven(preRoundingTotalMinor) - preRoundingTotalMinor;
  }

  /// Allocates [totalMinor] proportionally across [weights] using the
  /// Hare-Niemeyer largest-remainder method so `SUM(parts) == totalMinor`.
  static List<int> allocateByWeights(int totalMinor, List<int> weights) {
    if (weights.isEmpty) {
      throw ArgumentError.value(weights, 'weights', 'must not be empty');
    }
    var weightSumInt = 0;
    for (final weight in weights) {
      if (weight < 0) {
        throw ArgumentError.value(weight, 'weights', 'weights must be non-negative');
      }
      weightSumInt += weight;
    }
    if (weightSumInt <= 0) {
      throw ArgumentError.value(weights, 'weights', 'sum of weights must be positive');
    }

    final isNegative = totalMinor < 0;
    final absTotal = BigInt.from(totalMinor).abs();
    final weightSum = BigInt.from(weightSumInt);

    final shares = List<int>.filled(weights.length, 0);
    final remainders = List<BigInt>.filled(weights.length, BigInt.zero);
    var allocatedSum = BigInt.zero;

    for (var i = 0; i < weights.length; i++) {
      final numerator = absTotal * BigInt.from(weights[i]);
      final floorShare = numerator ~/ weightSum;
      shares[i] = floorShare.toInt();
      remainders[i] = numerator % weightSum;
      allocatedSum += floorShare;
    }

    final leftover = (absTotal - allocatedSum).toInt();
    final orderedIndices = List<int>.generate(weights.length, (int i) => i)
      ..sort((int a, int b) {
        final remCompare = remainders[b].compareTo(remainders[a]);
        if (remCompare != 0) {
          return remCompare;
        }
        return a.compareTo(b);
      });

    for (var i = 0; i < leftover; i++) {
      final index = orderedIndices[i];
      shares[index] = shares[index] + 1;
    }

    if (!isNegative) {
      return List<int>.unmodifiable(shares);
    }
    return List<int>.unmodifiable(shares.map((int value) => value == 0 ? 0 : -value));
  }

  /// Splits [totalMinor] equally across [partsCount] parts with zero loss.
  static List<int> allocateEqually(int totalMinor, int partsCount) {
    if (partsCount <= 0) {
      throw ArgumentError.value(partsCount, 'partsCount', 'must be greater than zero');
    }
    return allocateByWeights(totalMinor, List<int>.filled(partsCount, 1));
  }
}
