import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/screens/dashboard/widgets/count_up_currency_text.dart';
import 'package:raqmify/screens/dashboard/widgets/dashboard_balance_card.dart';
import 'package:raqmify/screens/dashboard/widgets/dashboard_split_summary_card.dart';

void main() {
  group('Module 10 Item 1: CountUpCurrencyText Tests', () {
    testWidgets('animates from 0.0 to target amount over 600 ms', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CountUpCurrencyText(
              amount: 1000.0,
            ),
          ),
        ),
      );

      // Initial frame: begins at 0.0
      expect(find.text('Rs 0'), findsOneWidget);

      // Midway (300 ms): intermediate count-up value
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Rs 0'), findsNothing);
      expect(find.text('Rs 1,000'), findsNothing);

      // End of animation (600 ms): reaches target amount
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Rs 1,000'), findsOneWidget);

      await tester.pumpAndSettle();
    });

    testWidgets('animates from previous value to new value when updated', (tester) async {
      double currentAmount = 500.0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return CountUpCurrencyText(
                  amount: currentAmount,
                );
              },
            ),
          ),
        ),
      );

      // Settle initial animation to 500
      await tester.pumpAndSettle();
      expect(find.text('Rs 500'), findsOneWidget);

      // Update amount to 1500
      currentAmount = 1500.0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return CountUpCurrencyText(
                  amount: currentAmount,
                );
              },
            ),
          ),
        ),
      );

      // At start of update, should not be 1500 yet
      expect(find.text('Rs 1,500'), findsNothing);

      // Finish update animation
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Rs 1,500'), findsOneWidget);

      await tester.pumpAndSettle();
    });

    testWidgets('skips animation immediately when disableAnimations is true', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: CountUpCurrencyText(
                amount: 25000.0,
              ),
            ),
          ),
        ),
      );

      // Immediately shows target value on initial frame
      expect(find.text('Rs 25,000'), findsOneWidget);
    });

    testWidgets('skips animation and displays masked string when isMasked is true', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CountUpCurrencyText(
              amount: 25000.0,
              isMasked: true,
            ),
          ),
        ),
      );

      // Displays masked token
      expect(find.text('Rs ••••••'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Rs ••••••'), findsOneWidget);
    });

    testWidgets('DashboardBalanceCard renders count-up numbers for total and daily avg', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DashboardBalanceCard(
              monthTotal: 12000.0,
              dynamicDailyAvg: 400.0,
              isPrivacyMasked: false,
              onToggleMask: () {},
              onAddExpense: () {},
              onSplitBill: () {},
              onAnalytics: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Rs 12,000'), findsOneWidget);
      expect(find.text('Daily Average: Rs 400'), findsOneWidget);
    });

    testWidgets('DashboardSplitSummaryCard renders count-up numbers for split balances', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DashboardSplitSummaryCard(
              amountYoureOwed: 3500.0,
              amountYouOwe: 1200.0,
              isMasked: false,
              onViewVault: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Rs 3,500'), findsOneWidget);
      expect(find.text('Rs 1,200'), findsOneWidget);
    });
  });
}
