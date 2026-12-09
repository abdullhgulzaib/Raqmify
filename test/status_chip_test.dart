import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/core/widgets/status_chip.dart';

void main() {
  group('Module 10 Item 2: StatusChip Tests', () {
    testWidgets('renders Unpaid status chip with label and icon', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: StatusChip.unpaid(),
            ),
          ),
        ),
      );

      expect(find.text('Unpaid'), findsOneWidget);
      expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
      expect(find.bySemanticsLabel('Status Unpaid'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('renders Under review status chip with label and icon', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: StatusChip.underReview(),
            ),
          ),
        ),
      );

      expect(find.text('Under review'), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
      expect(find.bySemanticsLabel('Status Under review'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('renders Verified status chip with label and icon', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Center(
              child: StatusChip.verified(),
            ),
          ),
        ),
      );

      expect(find.text('Verified'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.bySemanticsLabel('Status Verified'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('renders Rejected status chip with label and icon', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: StatusChip.rejected(),
            ),
          ),
        ),
      );

      expect(find.text('Rejected'), findsOneWidget);
      expect(find.byIcon(Icons.cancel_outlined), findsOneWidget);
      expect(find.bySemanticsLabel('Status Rejected'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('StatusChip.fromStatus parses string variations cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Column(
              children: [
                StatusChip.fromStatus('Settled'),
                StatusChip.fromStatus('UnderReview'),
                StatusChip.fromStatus('Paid'),
                StatusChip.fromStatus('Declined'),
                StatusChip.fromStatus('Unpaid'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Settled'), findsOneWidget);
      expect(find.text('Under review'), findsOneWidget);
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
      expect(find.text('Unpaid'), findsOneWidget);
    });
  });
}
