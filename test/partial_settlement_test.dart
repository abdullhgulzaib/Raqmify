import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/constants/api_constants.dart';
import 'package:raqmify/core/network/api_client.dart';
import 'package:raqmify/core/network/result.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/core/widgets/status_chip.dart';
import 'package:raqmify/models/net_settlement_model.dart';
import 'package:raqmify/models/split_expense_model.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:raqmify/screens/split_vault/widgets/settle_amount_sheet.dart';

void main() {
  group('Partial settlement model parsing', () {
    test('NetSettlementModel parses partial fields and defaults safely when omitted', () {
      final paid = NetSettlementModel.fromJson({
        'fromUserId': 'u_debtor',
        'fromUser': 'Rehman',
        'toUserId': 'u_creditor',
        'toUser': 'Gulu',
        'amount': 1000,
        'originalAmount': 2000,
        'paidSoFar': 1000,
        'hasPendingSettlement': true,
        'pendingSettlementId': 'set_1',
        'pendingSettlementAmount': 500,
        'breakdown': [
          {
            'expenseId': 'exp_1',
            'title': 'Groceries',
            'amount': 1200,
            'paidAmount': 1000,
            'remaining': 200,
            'status': 'PartiallyPaid',
          },
        ],
      });

      expect(paid.amount, 1000.0);
      expect(paid.originalAmount, 2000.0);
      expect(paid.paidSoFar, 1000.0);
      expect(paid.pendingSettlementAmount, 500.0);
      expect(paid.breakdown.single.paidAmount, 1000.0);
      expect(paid.breakdown.single.remaining, 200.0);
      expect(paid.breakdown.single.status, 'PartiallyPaid');

      final legacy = NetSettlementModel.fromJson({
        'fromUserId': 'u_debtor',
        'fromUser': 'Rehman',
        'toUserId': 'u_creditor',
        'toUser': 'Gulu',
        'amount': 800,
        'breakdown': [
          {
            'expenseId': 'exp_2',
            'title': 'Dinner',
            'amount': 800,
            'status': 'Unpaid',
          },
        ],
      });

      expect(legacy.originalAmount, 0.0);
      expect(legacy.paidSoFar, 0.0);
      expect(legacy.breakdown.single.paidAmount, 0.0);
      expect(legacy.breakdown.single.remaining, 800.0);
    });

    test('SettlementModel and SplitMemberShare parse partial fields tolerantly', () {
      final partial = SettlementModel.fromJson({
        '_id': 's_1',
        'fromUser': 'u_a',
        'fromUserName': 'Rehman',
        'toUser': 'u_b',
        'toUserName': 'Gulu',
        'amount': 1000,
        'isPartial': true,
        'remainingAfter': 1000,
        'status': 'UnderReview',
        'coveredExpenses': [
          {
            'expenseId': 'e_1',
            'title': 'Rent',
            'amount': 1200,
            'allocatedAmount': 1000,
            'previousStatus': 'Unpaid',
          },
        ],
      });

      expect(partial.isPartial, isTrue);
      expect(partial.remainingAfter, 1000.0);
      expect(partial.coveredExpenses.single.allocatedAmount, 1000.0);
      expect(partial.coveredExpenses.single.previousStatus, 'Unpaid');

      final legacy = SettlementModel.fromJson({
        '_id': 's_2',
        'fromUser': 'u_a',
        'toUser': 'u_b',
        'amount': 500,
        'status': 'Verified',
      });
      expect(legacy.isPartial, isFalse);
      expect(legacy.remainingAfter, 0.0);

      final share = SplitMemberShare.fromJson({
        'userId': 'u_a',
        'name': 'Rehman',
        'amount': 1200,
        'paidAmount': 1000,
        'status': 'PartiallyPaid',
      });
      expect(share.paidAmount, 1000.0);
      expect(share.remainingAmount, 200.0);
      expect(share.isPartiallyPaid, isTrue);
    });

    testWidgets('StatusChip renders Partly paid for PartiallyPaid status', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatusChip.fromStatus('PartiallyPaid'),
          ),
        ),
      );

      expect(find.text('Partly paid'), findsOneWidget);
    });
  });

  group('SettleAmountSheet widget tests', () {
    Widget buildSheet({required ValueChanged<double> onContinue}) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SettleAmountSheet(
            creditorName: 'Gulu',
            netBalance: 2000,
            onContinue: onContinue,
          ),
        ),
      );
    }

    testWidgets('full option emits full net balance and shows Rs 0 remaining', (tester) async {
      double? submitted;
      await tester.pumpWidget(buildSheet(onContinue: (val) => submitted = val));

      expect(find.text('You owe Gulu Rs 2,000'), findsOneWidget);
      expect(find.text('Pay full (Rs 2,000)'), findsOneWidget);
      expect(find.text('Remaining after this payment: Rs 0'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settle_continue_button')));
      await tester.pump();

      expect(submitted, 2000.0);
    });

    testWidgets('part option with 50% quick chip updates remaining line and emits 1000', (tester) async {
      double? submitted;
      await tester.pumpWidget(buildSheet(onContinue: (val) => submitted = val));

      await tester.tap(find.text('Pay part'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quick_pct_50')));
      await tester.pumpAndSettle();

      expect(find.text('Remaining after this payment: Rs 1,000'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settle_continue_button')));
      await tester.pump();

      expect(submitted, 1000.0);
    });

    testWidgets('part option validates zero and amounts over net balance', (tester) async {
      double? submitted;
      await tester.pumpWidget(buildSheet(onContinue: (val) => submitted = val));

      await tester.tap(find.text('Pay part'));
      await tester.pumpAndSettle();

      // Test 0
      await tester.enterText(find.byKey(const Key('partial_amount_field')), '0');
      await tester.tap(find.byKey(const Key('settle_continue_button')));
      await tester.pump();

      expect(find.text('Enter at least Rs 1.'), findsOneWidget);
      expect(submitted, isNull);

      // Test over N
      await tester.enterText(find.byKey(const Key('partial_amount_field')), '2500');
      await tester.tap(find.byKey(const Key('settle_continue_button')));
      await tester.pump();

      expect(find.text('Amount cannot exceed Rs 2,000.'), findsOneWidget);
      expect(submitted, isNull);
    });
  });

  group('SplitProvider.createSettlement', () {
    test('sends chosen partial amount X in POST body and refreshes on 409', () async {
      Map<String, dynamic>? capturedPostBody;
      int summaryFetchCount = 0;
      bool failWith409 = false;

      final dio = Dio(BaseOptions(baseUrl: 'https://test.local/api'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.method == 'POST' && options.path.endsWith(ApiConstants.settlements)) {
              capturedPostBody = Map<String, dynamic>.from(options.data as Map);
              if (failWith409) {
                return handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.badResponse,
                    response: Response(
                      requestOptions: options,
                      statusCode: 409,
                      data: {'error': 'Balance changed', 'currentNet': 1500},
                    ),
                  ),
                );
              }
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 201,
                  data: {
                    'settlement': {
                      '_id': 'set_partial',
                      'fromUser': 'u_debtor',
                      'toUser': 'u_creditor',
                      'amount': options.data['amount'],
                      'isPartial': true,
                      'remainingAfter': 1000,
                      'status': 'UnderReview',
                    },
                  },
                ),
              );
            }
            if (options.method == 'GET' && options.path.endsWith(ApiConstants.splitVaultSummary)) {
              summaryFetchCount++;
              return handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'groups': [],
                    'expenses': [],
                    'netSettlements': [],
                    'settlements': [],
                    'pendingSettlementsToVerify': [],
                    'pendingSettlementsSubmitted': [],
                  },
                ),
              );
            }
            return handler.next(options);
          },
        ),
      );

      final provider = SplitProvider(apiClient: ApiClient(dio: dio));

      // 1. Successful partial settlement sends exact amount X
      final okResult = await provider.createSettlement(
        toUserId: 'u_creditor',
        amount: 1000.0,
        method: 'Easypaisa',
        transactionId: 'EP-1000',
        currentUserId: 'u_debtor',
      );
      expect(okResult, isA<Success<SettlementModel>>());
      expect(capturedPostBody?['amount'], 1000.0);
      expect(summaryFetchCount, 1);

      // 2. HTTP 409 triggers balance refresh
      failWith409 = true;
      final conflictResult = await provider.createSettlement(
        toUserId: 'u_creditor',
        amount: 2500.0,
        method: 'Easypaisa',
        transactionId: 'EP-2500',
        currentUserId: 'u_debtor',
      );
      expect(conflictResult, isA<Failure<SettlementModel>>());
      expect(summaryFetchCount, 2);
    });
  });
}
