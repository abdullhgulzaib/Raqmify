import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/screens/auth/widgets/pin_dots.dart';

void main() {
  Widget wrap(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('Chunk C1: PinDots widget tests', () {
    testWidgets('renders capsule and accurate filled vs empty dot colours in light mode', (tester) async {
      await tester.pumpWidget(
        wrap(const PinDots(length: 4, filled: 2)),
      );

      final capsule = tester.widget<Container>(find.byKey(const Key('pin_dots_capsule')));
      final capsuleDeco = capsule.decoration! as BoxDecoration;
      expect(capsuleDeco.color, AppPalette.light.card);
      expect(capsuleDeco.borderRadius, BorderRadius.circular(28));

      for (var i = 0; i < 4; i++) {
        final dot = tester.widget<AnimatedContainer>(find.byKey(Key('pin_dot_$i')));
        final deco = dot.decoration! as BoxDecoration;
        if (i < 2) {
          expect(deco.color, AppPalette.light.primary);
          expect((deco.border! as Border).top.color, AppPalette.light.primary);
        } else {
          expect(deco.color, Colors.transparent);
          expect((deco.border! as Border).top.color, AppPalette.light.secondary);
        }
      }
    });

    testWidgets('renders error state with error fill and border in dark mode', (tester) async {
      await tester.pumpWidget(
        wrap(
          const PinDots(length: 4, filled: 4, hasError: true),
          theme: AppTheme.darkTheme,
        ),
      );

      final capsule = tester.widget<Container>(find.byKey(const Key('pin_dots_capsule')));
      final capsuleDeco = capsule.decoration! as BoxDecoration;
      expect(capsuleDeco.color, AppPalette.dark.card);

      for (var i = 0; i < 4; i++) {
        final dot = tester.widget<AnimatedContainer>(find.byKey(Key('pin_dot_$i')));
        final deco = dot.decoration! as BoxDecoration;
        expect(deco.color, AppPalette.dark.error);
        expect((deco.border! as Border).top.color, AppPalette.dark.error);
      }
    });

    testWidgets('animates newly filled dot without error', (tester) async {
      await tester.pumpWidget(wrap(const PinDots(length: 4, filled: 1)));
      await tester.pumpWidget(wrap(const PinDots(length: 4, filled: 2)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      final dot1 = tester.widget<AnimatedContainer>(find.byKey(const Key('pin_dot_1')));
      final deco1 = dot1.decoration! as BoxDecoration;
      expect(deco1.color, AppPalette.light.primary);
    });
  });
}
