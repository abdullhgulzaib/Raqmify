import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/network/api_client.dart';
import 'package:raqmify/core/widgets/raqmify_motion.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:raqmify/screens/dashboard/widgets/dashboard_balance_card.dart';
import 'package:raqmify/screens/split_vault/widgets/split_balances_tab_view.dart';

void main() {
  group('RaqmifyLoader', () {
    testWidgets('builds, has Semantics label Loading, and disposes without errors',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: RaqmifyLoader(size: 48),
            ),
          ),
        ),
      );

      expect(find.byType(RaqmifyLoader), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Replace tree to test dispose without errors
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('stops animating when disableAnimations is true', (tester) async {
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: RaqmifyLoader(),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(RaqmifyLoader), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);

      // Should not throw or fail
      await tester.pump(const Duration(milliseconds: 300));
    });
  });

  group('RaqmifySuccess', () {
    testWidgets('calls onDone exactly once after its animation', (tester) async {
      var doneCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: RaqmifySuccess(
                onDone: () => doneCount++,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(RaqmifySuccess), findsOneWidget);
      expect(find.bySemanticsLabel('Completed'), findsOneWidget);
      expect(doneCount, 0);

      // Halfway through 900ms duration
      await tester.pump(const Duration(milliseconds: 450));
      expect(doneCount, 0);

      // Finish animation
      await tester.pump(const Duration(milliseconds: 500));
      expect(doneCount, 1);

      // Additional pumps do not re-trigger onDone
      await tester.pump(const Duration(milliseconds: 500));
      expect(doneCount, 1);
    });

    testWidgets('calls onDone immediately when disableAnimations is true',
        (tester) async {
      var doneCount = 0;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: RaqmifySuccess(
                  onDone: () => doneCount++,
                ),
              ),
            ),
          ),
        ),
      );

      expect(doneCount, 1);

      await tester.pump(const Duration(milliseconds: 1000));
      expect(doneCount, 1);
    });
  });

  group('RaqmifyPrivacyMark', () {
    testWidgets(
        'changes between revealed true and false without errors and exposes Semantics labels',
        (tester) async {
      bool revealed = true;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              home: Scaffold(
                body: Column(
                  children: [
                    RaqmifyPrivacyMark(revealed: revealed),
                    TextButton(
                      onPressed: () => setState(() => revealed = !revealed),
                      child: const Text('Toggle'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

      expect(find.byType(RaqmifyPrivacyMark), findsOneWidget);
      expect(find.bySemanticsLabel('Balances visible'), findsOneWidget);
      expect(find.bySemanticsLabel('Balances hidden'), findsNothing);

      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Balances visible'), findsNothing);
      expect(find.bySemanticsLabel('Balances hidden'), findsOneWidget);

      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Balances visible'), findsOneWidget);
      expect(find.bySemanticsLabel('Balances hidden'), findsNothing);
    });
  });

  group('Module 5: Privacy Toggle Integration', () {
    testWidgets('DashboardBalanceCard displays RaqmifyPrivacyMark with correct revealed state',
        (tester) async {
      bool isMasked = true;
      var toggled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return DashboardBalanceCard(
                  monthTotal: 5000,
                  dynamicDailyAvg: 166.6,
                  isPrivacyMasked: isMasked,
                  onToggleMask: () {
                    toggled = true;
                    setState(() => isMasked = !isMasked);
                  },
                  onAddExpense: () {},
                  onSplitBill: () {},
                  onAnalytics: () {},
                );
              },
            ),
          ),
        ),
      );

      // When masked, revealed should be false => 'Balances hidden'
      expect(find.byType(RaqmifyPrivacyMark), findsOneWidget);
      expect(find.bySemanticsLabel('Balances hidden'), findsOneWidget);
      expect(find.bySemanticsLabel('Balances visible'), findsNothing);

      // Unmask directly without PIN verification modal when not masked or directly toggled
      isMasked = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardBalanceCard(
              monthTotal: 5000,
              dynamicDailyAvg: 166.6,
              isPrivacyMasked: isMasked,
              onToggleMask: () => toggled = true,
              onAddExpense: () {},
              onSplitBill: () {},
              onAnalytics: () {},
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Balances visible'), findsOneWidget);
      expect(find.bySemanticsLabel('Balances hidden'), findsNothing);

      // Tapping when unmasked calls onToggleMask directly
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(toggled, isTrue);
    });
  });

  group('Module 6: All Settled Success Animation Integration', () {
    testWidgets('SplitBalancesTabView shows RaqmifySuccess(size: 88) when net debts are empty',
        (tester) async {
      final client = ApiClient();
      final provider = SplitProvider(apiClient: client);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SplitBalancesTabView(
              splitProvider: provider,
              currentUserId: 'user_test',
              isMasked: false,
            ),
          ),
        ),
      );

      // Verify RaqmifySuccess and empty state texts appear
      expect(find.byType(RaqmifySuccess), findsOneWidget);
      expect(find.text('You are all settled'), findsOneWidget);
      expect(find.text('No outstanding balances in your groups.'), findsOneWidget);

      // Pump through animation
      await tester.pump(const Duration(milliseconds: 1000));

      // Rebuild (simulating a poll)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SplitBalancesTabView(
              splitProvider: provider,
              currentUserId: 'user_test',
              isMasked: false,
            ),
          ),
        ),
      );

      // RaqmifySuccess is still present and text remains unchanged
      expect(find.byType(RaqmifySuccess), findsOneWidget);
      expect(find.text('You are all settled'), findsOneWidget);
      expect(find.text('No outstanding balances in your groups.'), findsOneWidget);
    });
  });
}
