import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/widgets/raqmify_action.dart';
import 'package:raqmify/core/widgets/raqmify_motion.dart';

void main() {
  group('runWithRise', () {
    testWidgets('fast task (< 250 ms) returns result without showing loader',
        (tester) async {
      late bool result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await runWithRise(
                  context,
                  () async {
                    await Future<void>.delayed(const Duration(milliseconds: 50));
                    return true;
                  },
                  message: 'Deleting expense',
                  showAfter: const Duration(milliseconds: 250),
                );
              },
              child: const Text('Run'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Run'));
      // Advance by 60ms (fast task finishes before 250ms showAfter)
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 10));

      expect(find.byType(RaqmifyLoader), findsNothing);
      expect(result, isTrue);
    });

    testWidgets('slow task (> 250 ms) shows loader and preserves minVisible duration',
        (tester) async {
      late bool result;
      final completer = Completer<bool>();

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await runWithRise(
                  context,
                  () => completer.future,
                  message: 'Deleting group',
                  showAfter: const Duration(milliseconds: 250),
                  minVisible: const Duration(milliseconds: 700),
                );
              },
              child: const Text('Run'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Run'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(RaqmifyLoader), findsNothing);

      // Past showAfter (250ms) -> loader dialog opens
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(RaqmifyLoader), findsOneWidget);
      expect(find.text('Deleting group'), findsOneWidget);

      // Complete the task at 400ms after showAfter
      completer.complete(true);
      await tester.pump(const Duration(milliseconds: 100));

      // Task completed, but minVisible (700ms) has not elapsed yet -> loader remains visible
      expect(find.byType(RaqmifyLoader), findsOneWidget);

      // Advance past remaining minVisible duration (700ms) and route pop transition (200ms)
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(RaqmifyLoader), findsNothing);
      expect(result, isTrue);
    });

    testWidgets('failed task returns false', (tester) async {
      late bool result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await runWithRise(
                  context,
                  () async => false,
                  message: 'Deleting expense',
                );
              },
              child: const Text('Run'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
    });
  });
}
