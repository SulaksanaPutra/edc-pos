import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/value_objects/money.dart';

abstract final class IdrRounding {
  static final BigInt _bpsScale = BigInt.from(PosInvariants.basisPointsScale);
  static final BigInt _halfBpsScale = _bpsScale ~/ BigInt.two;
  static const int _cashStep = PosInvariants.cashRoundingStepMinor;
  static const int _halfCashStep = _cashStep ~/ 2;

  static Money applyBasisPoints(Money amountMinor, int basisPoints) {
    if (amountMinor.isZero || basisPoints == 0) {
      return Money(0, currencyCode: amountMinor.currencyCode);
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
    return Money(signed.toInt(), currencyCode: amountMinor.currencyCode);
  }

  static Money roundToNearest50HalfEven(Money amountMinor) {
    if (amountMinor.isZero) {
      return Money(0, currencyCode: amountMinor.currencyCode);
    }
    final isNegative = amountMinor.isNegative;
    final absAmount = amountMinor.minor.abs();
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
    return Money(isNegative ? -roundedAbs : roundedAbs, currencyCode: amountMinor.currencyCode);
  }

  static Money cashRoundingDelta(Money preRoundingTotalMinor) {
    return roundToNearest50HalfEven(preRoundingTotalMinor) - preRoundingTotalMinor;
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

    final currency = totalMinor.currencyCode;
    if (!isNegative) {
      return List<Money>.unmodifiable(
        shares.map((int value) => Money(value, currencyCode: currency)),
      );
    }
    return List<Money>.unmodifiable(
      shares.map((int value) => Money(value == 0 ? 0 : -value, currencyCode: currency)),
    );
  }

  static List<Money> allocateEqually(Money totalMinor, int partsCount) {
    if (partsCount <= 0) {
      throw ArgumentError.value(partsCount, 'partsCount', 'must be greater than zero');
    }
    return allocateByWeights(totalMinor, List<int>.filled(partsCount, 1));
  }
}
