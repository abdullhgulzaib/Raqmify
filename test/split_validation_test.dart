import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/logic/money.dart';
import 'package:raqmify/core/logic/split_validation.dart';

void main() {
  const payerId = 'user_payer';

  group('Chunk C2: validateSplitInput', () {
    test('Abdullah only, Exact 70 -> total 70, one share of 70, payer absent: valid', () {
      final result = validateSplitInput(
        splitType: 'Custom',
        typedTotal: null,
        payerId: payerId,
        participants: [
          ParticipantInput(
            userId: 'user_abdullah',
            name: 'Abdullah',
            amount: Money.fromRupees(70),
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.error, isNull);
      expect(result.total, Money.fromRupees(70));
      expect(result.shares.length, 1);
      expect(result.shares.first.userId, 'user_abdullah');
      expect(result.shares.first.amount, Money.fromRupees(70));
      expect(result.shares.any((s) => s.userId == payerId), isFalse);
    });

    test('Rana 190 + Rehman 150, Exact -> total 340, valid', () {
      final result = validateSplitInput(
        splitType: 'Custom',
        typedTotal: Money.fromRupees(999), // ignored in Custom mode
        payerId: payerId,
        participants: [
          ParticipantInput(
            userId: 'user_rana',
            name: 'Rana',
            amount: Money.fromRupees(190),
          ),
          ParticipantInput(
            userId: 'user_rehman',
            name: 'Rehman',
            amount: Money.fromRupees(150),
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.total, Money.fromRupees(340));
      expect(result.shares.length, 2);
      expect(result.shares[0].amount, Money.fromRupees(190));
      expect(result.shares[1].amount, Money.fromRupees(150));
    });

    test('Exact with nobody selected or only payer selected -> error', () {
      final emptyResult = validateSplitInput(
        splitType: 'Custom',
        payerId: payerId,
        participants: const [],
      );
      expect(emptyResult.isValid, isFalse);
      expect(emptyResult.error, 'Select at least one member who owes you.');

      final payerOnlyResult = validateSplitInput(
        splitType: 'Custom',
        payerId: payerId,
        participants: [
          ParticipantInput(
            userId: payerId,
            name: 'Gulu (You)',
            amount: Money.fromRupees(100),
          ),
        ],
      );
      expect(payerOnlyResult.isValid, isFalse);
      expect(payerOnlyResult.error, 'Select at least one member who owes you.');
    });

    test('Exact with a selected row of 0 -> error naming the person', () {
      final result = validateSplitInput(
        splitType: 'Custom',
        payerId: payerId,
        participants: [
          ParticipantInput(
            userId: 'user_rana',
            name: 'Rana',
            amount: Money.fromRupees(190),
          ),
          ParticipantInput(
            userId: 'user_rehman',
            name: 'Rehman',
            amount: Money.zero(),
          ),
        ],
      );

      expect(result.isValid, isFalse);
      expect(result.error, 'Enter an amount for Rehman or untick them.');
    });

    test('Equal 100 with one other member selected, payer unticked -> member owes 100', () {
      final result = validateSplitInput(
        splitType: 'Equal',
        typedTotal: Money.fromRupees(100),
        payerId: payerId,
        participants: const [
          ParticipantInput(
            userId: 'user_abdullah',
            name: 'Abdullah',
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.total, Money.fromRupees(100));
      expect(result.shares.length, 1);
      expect(result.shares.first.amount, Money.fromRupees(100));
      expect(result.shares.first.percentage, 100.0);
    });

    test('Percentage with one member at 100% -> valid; sum != 100 -> error', () {
      final validResult = validateSplitInput(
        splitType: 'Percentage',
        typedTotal: Money.fromRupees(250),
        payerId: payerId,
        participants: const [
          ParticipantInput(
            userId: 'user_abdullah',
            name: 'Abdullah',
            percentage: 100.0,
          ),
        ],
      );
      expect(validResult.isValid, isTrue);
      expect(validResult.shares.single.amount, Money.fromRupees(250));

      final invalidSum = validateSplitInput(
        splitType: 'Percentage',
        typedTotal: Money.fromRupees(250),
        payerId: payerId,
        participants: const [
          ParticipantInput(
            userId: 'user_abdullah',
            name: 'Abdullah',
            percentage: 60.0,
          ),
          ParticipantInput(
            userId: 'user_rana',
            name: 'Rana',
            percentage: 30.0,
          ),
        ],
      );
      expect(invalidSum.isValid, isFalse);
      expect(invalidSum.error, contains('100%'));
    });

    test('Paisa safety: Exact 33.33 + 66.67 -> total 100.00', () {
      final result = validateSplitInput(
        splitType: 'Custom',
        payerId: payerId,
        participants: [
          ParticipantInput(
            userId: 'user_a',
            name: 'Ali',
            amount: Money.fromRupees(33.33),
          ),
          ParticipantInput(
            userId: 'user_b',
            name: 'Bilal',
            amount: Money.fromRupees(66.67),
          ),
        ],
      );

      expect(result.isValid, isTrue);
      expect(result.total, const Money.fromPaisa(10000));
      expect(result.total.inRupees, 100.0);
    });
  });
}
