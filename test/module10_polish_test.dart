import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/models/net_settlement_model.dart';
import 'package:raqmify/providers/auth_provider.dart';
import 'package:raqmify/providers/expense_provider.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:raqmify/screens/expenses/expenses_tab.dart';
import 'package:raqmify/screens/split_vault/widgets/settlement_proof_modal.dart';

void main() {
  group('Module 10 Items 4 & 5: List Animations & Receipt Hero Tests', () {
    testWidgets('ExpensesTab wraps expense list in AnimatedSwitcher for state transitions', (tester) async {
      final authProvider = AuthProvider();
      final expenseProvider = ExpenseProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: ExpensesTab(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(AnimatedSwitcher), findsWidgets);
    });

    testWidgets('SettlementProofModal showReviewNetSettlement creates Hero widget with unique tag', (tester) async {
      final splitProvider = SplitProvider();
      final expenseProvider = ExpenseProvider();
      const settlement = SettlementModel(
        id: 'settle_test_hero_99',
        fromUser: 'user_debtor',
        fromUserName: 'Zubair',
        toUser: 'user_creditor',
        toUserName: 'Rana',
        amount: 2500.0,
        proof: SettlementProofModel(
          transactionId: 'TXN123456',
          imageUrl: 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          method: 'Easypaisa',
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SplitProvider>.value(value: splitProvider),
            ChangeNotifierProvider<ExpenseProvider>.value(value: expenseProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    SettlementProofModal.showReviewNetSettlement(
                      context: context,
                      settlement: settlement,
                      currentUserId: 'user_creditor',
                    );
                  },
                  child: const Text('Open Review'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Review'));
      await tester.pumpAndSettle();

      // Verify the dialog opened with the Hero tag on thumbnail
      final heroFinder = find.byWidgetPredicate(
        (w) => w is Hero && w.tag == 'receipt_net_settle_test_hero_99',
      );
      expect(heroFinder, findsOneWidget);
    });
  });
}
