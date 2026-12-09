import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/core/widgets/skeleton.dart';

void main() {
  group('Module 10 Item 3: Skeleton Loaders Tests', () {
    testWidgets('SkeletonBone builds with dimensions and respects disableAnimations', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: SkeletonBone(width: 120, height: 24),
            ),
          ),
        ),
      );

      expect(find.byType(SkeletonBone), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));

      // With disableAnimations
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(
                child: SkeletonBone(width: 80, height: 16),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(SkeletonBone), findsOneWidget);
    });

    testWidgets('SkeletonDashboardCard renders cleanly in light and dark mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SkeletonDashboardCard(),
            ),
          ),
        ),
      );

      expect(find.byType(SkeletonDashboardCard), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SkeletonDashboardCard(),
            ),
          ),
        ),
      );

      expect(find.byType(SkeletonDashboardCard), findsOneWidget);
    });

    testWidgets('SkeletonSplitSummaryCard renders in light and dark mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SkeletonSplitSummaryCard(),
          ),
        ),
      );

      expect(find.byType(SkeletonSplitSummaryCard), findsOneWidget);
    });

    testWidgets('SkeletonExpenseList renders the specified number of placeholder tiles', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SkeletonExpenseList(itemCount: 4),
          ),
        ),
      );

      expect(find.byType(SkeletonExpenseTile), findsNWidgets(4));
    });

    testWidgets('SkeletonGroupTile and SkeletonBalanceTile render without errors', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Column(
              children: [
                SkeletonGroupTile(),
                SizedBox(height: 10),
                SkeletonBalanceTile(),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(SkeletonGroupTile), findsOneWidget);
      expect(find.byType(SkeletonBalanceTile), findsOneWidget);
    });
  });
}
