import 'money.dart';
import 'split_calculator.dart';

/// Input row representing a selected participant in a split expense.
class ParticipantInput {
  final String userId;
  final String name;
  final Money amount;
  final double percentage;

  const ParticipantInput({
    required this.userId,
    required this.name,
    this.amount = const Money.fromPaisa(0),
    this.percentage = 0.0,
  });
}

/// Validated per-participant share calculated in exact integer paisa.
class ValidatedShare {
  final String userId;
  final String name;
  final Money amount;
  final double percentage;

  const ValidatedShare({
    required this.userId,
    required this.name,
    required this.amount,
    required this.percentage,
  });
}

/// Result returned by [validateSplitInput].
class SplitInputResult {
  final bool isValid;
  final Money total;
  final List<ValidatedShare> shares;
  final String? error;

  const SplitInputResult._({
    required this.isValid,
    required this.total,
    required this.shares,
    this.error,
  });

  factory SplitInputResult.ok({
    required Money total,
    required List<ValidatedShare> shares,
  }) {
    return SplitInputResult._(
      isValid: true,
      total: total,
      shares: shares,
    );
  }

  factory SplitInputResult.err(String error) {
    return SplitInputResult._(
      isValid: false,
      total: Money.zero(),
      shares: const [],
      error: error,
    );
  }
}

/// Validates and computes a split expense in integer paisa.
///
/// [participants] must contain only the selected (ticked) rows.
/// - Requires at least one selected participant whose [ParticipantInput.userId] != [payerId].
/// - Payer row is optional in every mode.
/// - Exact ('Custom'): total is the exact paisa sum of selected participant amounts
///   ([typedTotal] is ignored); every selected participant must have amount > 0.
/// - Equal: [typedTotal] must be > 0; shares are divided via [SplitCalculator.calculateEqualSplit].
/// - Percentage: [typedTotal] must be > 0; percentages must sum to 100 and each > 0;
///   shares are divided via [SplitCalculator.calculatePercentageSplit].
SplitInputResult validateSplitInput({
  required String splitType,
  Money? typedTotal,
  required List<ParticipantInput> participants,
  required String payerId,
}) {
  final hasNonPayer = participants.any((p) => p.userId != payerId);
  if (!hasNonPayer) {
    return SplitInputResult.err('Select at least one member who owes you.');
  }

  if (splitType == 'Custom') {
    var totalPaisa = 0;
    for (final p in participants) {
      if (!p.amount.isPositive) {
        final displayName = p.name.replaceAll(' (You)', '').trim();
        return SplitInputResult.err(
          'Enter an amount for ${displayName.isEmpty ? 'each selected member' : displayName} or untick them.',
        );
      }
      totalPaisa += p.amount.paisa;
    }

    final total = Money.fromPaisa(totalPaisa);
    final shares = participants.map((p) {
      final pct = totalPaisa > 0 ? (p.amount.paisa * 100.0 / totalPaisa) : 0.0;
      return ValidatedShare(
        userId: p.userId,
        name: p.name.replaceAll(' (You)', '').trim(),
        amount: p.amount,
        percentage: pct,
      );
    }).toList();

    return SplitInputResult.ok(total: total, shares: shares);
  }

  if (typedTotal == null || !typedTotal.isPositive) {
    return SplitInputResult.err('Please enter a valid total amount.');
  }

  if (splitType == 'Equal') {
    final ids = participants.map((p) => p.userId).toList();
    final computed = SplitCalculator.calculateEqualSplit(
      total: typedTotal,
      participantIds: ids,
    );
    final pct = 100.0 / participants.length;
    final shares = participants.map((p) {
      return ValidatedShare(
        userId: p.userId,
        name: p.name.replaceAll(' (You)', '').trim(),
        amount: computed[p.userId] ?? Money.zero(),
        percentage: pct,
      );
    }).toList();
    return SplitInputResult.ok(total: typedTotal, shares: shares);
  }

  if (splitType == 'Percentage') {
    final pctMap = <String, double>{};
    for (final p in participants) {
      if (p.percentage <= 0) {
        final displayName = p.name.replaceAll(' (You)', '').trim();
        return SplitInputResult.err(
          'Enter a percentage for ${displayName.isEmpty ? 'each selected member' : displayName} or untick them.',
        );
      }
      pctMap[p.userId] = p.percentage;
    }

    try {
      final computed = SplitCalculator.calculatePercentageSplit(
        total: typedTotal,
        percentages: pctMap,
      );
      final shares = participants.map((p) {
        return ValidatedShare(
          userId: p.userId,
          name: p.name.replaceAll(' (You)', '').trim(),
          amount: computed[p.userId] ?? Money.zero(),
          percentage: p.percentage,
        );
      }).toList();
      return SplitInputResult.ok(total: typedTotal, shares: shares);
    } on SplitCalculationException catch (e) {
      return SplitInputResult.err(e.message);
    }
  }

  return SplitInputResult.err('Unsupported split mode: $splitType');
}
