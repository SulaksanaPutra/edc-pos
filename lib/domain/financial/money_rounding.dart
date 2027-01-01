import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/value_objects/money.dart';

abstract final class MoneyRounding {
  static final BigInt _bpsScale = BigInt.from(PosInvariants.basisPointsScale);
  static final BigInt _halfBpsScale = _bpsScale ~/ BigInt.two;

  static Money applyBasisPoints(Money amountMinor, int basisPoints) {
    if (amountMinor.isZero || basisPoints == 0) {
      return Money.zero(amountMinor.currency);
    }
    final isNegative = amountMinor.isNegative != (basisPoints < 0);
    final numerator = BigInt.from(amountMinor.minor).abs() * BigInt.from(basisPoints).abs();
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
    return Money(signed.toInt(), amountMinor.currency);
  }

  static Money roundToStepHalfEven(Money amountMinor, Money step) {
    if (!step.isPositive) {
      throw ArgumentError.value(step, 'step', 'must be greater than zero');
    }
    final absAmount = amountMinor.abs().minor;
    final quotient = absAmount ~/ step.minor;
    final doubledRemainder = (absAmount % step.minor) * 2;
    final roundsUp =
        doubledRemainder > step.minor || (doubledRemainder == step.minor && quotient.isOdd);
    final rounded = step * (roundsUp ? quotient + 1 : quotient);
    return amountMinor.isNegative ? -rounded : rounded;
  }

  static Money cashRoundingDelta(Money preRoundingTotalMinor, Money step) =>
      roundToStepHalfEven(preRoundingTotalMinor, step) - preRoundingTotalMinor;

  static int proportionalShare({required int total, required int part, required int whole}) {
    if (whole <= 0 || part < 0 || part > whole) {
      throw ArgumentError('part $part must be between 0 and a positive whole, got $whole');
    }
    return (BigInt.from(total) * BigInt.from(part) ~/ BigInt.from(whole)).toInt();
  }

  static List<Money> allocateByWeights(Money totalMinor, List<int> weights) {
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

    final isNegative = totalMinor.isNegative;
    final absTotal = BigInt.from(totalMinor.minor).abs();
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

    final currency = totalMinor.currency;
    if (!isNegative) {
      return List<Money>.unmodifiable(shares.map((int value) => Money(value, currency)));
    }
    return List<Money>.unmodifiable(
      shares.map((int value) => Money(value == 0 ? 0 : -value, currency)),
    );
  }

  static List<Money> allocateEqually(Money totalMinor, int partsCount) {
    if (partsCount <= 0) {
      throw ArgumentError.value(partsCount, 'partsCount', 'must be greater than zero');
    }
    return allocateByWeights(totalMinor, List<int>.filled(partsCount, 1));
  }
}
