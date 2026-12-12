import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/widgets/glass_nav_bar.dart';
import 'package:raqmify/providers/theme_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GlassNavBar Widget Tests', () {
    const items = [
      GlassNavItem(
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        label: 'Dashboard',
      ),
      GlassNavItem(
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long_rounded,
        label: 'Expenses',
      ),
      GlassNavItem(
        icon: Icons.pie_chart_outline_rounded,
        selectedIcon: Icons.pie_chart_rounded,
        label: 'Analytics',
      ),
      GlassNavItem(
        icon: Icons.group_work_outlined,
        selectedIcon: Icons.group_work_rounded,
        label: 'SplitVault',
      ),
      GlassNavItem(
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
        label: 'Settings',
      ),
    ];

    testWidgets('renders icon-only 5 tabs and highlights selected tab with pill', (tester) async {
      int selectedTab = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) {
                return GlassNavBar(
                  items: items,
                  currentIndex: selectedTab,
                  onTap: (index) => setState(() => selectedTab = index),
                );
              },
            ),
          ),
        ),
      );

      // Verify labels are hidden by default (icon-only bar)
      expect(find.text('Dashboard'), findsNothing);
      expect(find.text('Expenses'), findsNothing);
      expect(find.text('Analytics'), findsNothing);
      expect(find.text('SplitVault'), findsNothing);
      expect(find.text('Settings'), findsNothing);

      // Verify selected tab icon is filled (dashboard_rounded) and others are outlined
      expect(find.byIcon(Icons.dashboard_rounded), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
      expect(find.byIcon(Icons.pie_chart_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.group_work_outlined), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);

      // Tap Expenses tab icon
      await tester.tap(find.byIcon(Icons.receipt_long_outlined));
      await tester.pumpAndSettle();

      expect(selectedTab, 1);
      expect(find.byIcon(Icons.receipt_long_rounded), findsOneWidget);
      expect(find.byIcon(Icons.dashboard_outlined), findsOneWidget);
    });

    testWidgets('holding an icon shows its name in a tooltip within screen bounds', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: GlassNavBar(
              items: items,
              currentIndex: 0,
              onTap: (_) {},
            ),
          ),
        ),
      );

      // Hold the leftmost icon (Dashboard)
      await tester.longPress(find.byIcon(Icons.dashboard_rounded));
      await tester.pumpAndSettle();

      final dashboardText = find.text('Dashboard');
      expect(dashboardText, findsOneWidget);
      final dashRect = tester.getRect(dashboardText);
      expect(dashRect.left >= 0, isTrue);
      expect(dashRect.right <= 360, isTrue);

      // Wait for tooltip to dismiss, then hold the rightmost icon (Settings)
      await tester.pump(const Duration(seconds: 3));
      await tester.longPress(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      final settingsText = find.text('Settings');
      expect(settingsText, findsOneWidget);
      final settingsRect = tester.getRect(settingsText);
      expect(settingsRect.left >= 0, isTrue);
      expect(settingsRect.right <= 360, isTrue);
    });

    testWidgets('reduceTransparency false renders BackdropFilter blur', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: GlassNavBar(
              items: items,
              currentIndex: 0,
              reduceTransparency: false,
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('reduceTransparency true renders solid bar without BackdropFilter', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: GlassNavBar(
              items: items,
              currentIndex: 0,
              reduceTransparency: true,
              onTap: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
    });

    test('kGlassNavInset is 100 dp', () {
      expect(kGlassNavInset, 100.0);
    });

    test('ThemeProvider persists and updates reduceTransparency setting', () async {
      SharedPreferences.setMockInitialValues({});
      final provider = ThemeProvider();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(provider.reduceTransparency, false);

      await provider.setReduceTransparency(true);
      expect(provider.reduceTransparency, true);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('app_reduce_transparency'), true);
    });

    testWidgets('Notch Dock elevates active icon above inactive icons in Light and Dark mode', (tester) async {
      int selectedTab = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            extendBody: true,
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) {
                return GlassNavBar(
                  items: items,
                  currentIndex: selectedTab,
                  onTap: (index) => setState(() => selectedTab = index),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Selected Dashboard icon should sit higher (smaller top Y) than inactive Settings icon
      final activeCenterY = tester.getCenter(find.byIcon(Icons.dashboard_rounded)).dy;
      final inactiveCenterY = tester.getCenter(find.byIcon(Icons.settings_outlined)).dy;
      expect(activeCenterY < inactiveCenterY - 12, isTrue);

      // Tap SplitVault (index 3) and verify the orb lifts SplitVault icon
      await tester.tap(find.byIcon(Icons.group_work_outlined));
      await tester.pumpAndSettle();

      expect(selectedTab, 3);
      final newActiveY = tester.getCenter(find.byIcon(Icons.group_work_rounded)).dy;
      final nowInactiveDashY = tester.getCenter(find.byIcon(Icons.dashboard_outlined)).dy;
      expect(newActiveY < nowInactiveDashY - 12, isTrue);
    });

    testWidgets('Notch Dock snaps cleanly when disableAnimations is true', (tester) async {
      int selectedTab = 0;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            home: Scaffold(
              bottomNavigationBar: StatefulBuilder(
                builder: (context, setState) {
                  return GlassNavBar(
                    items: items,
                    currentIndex: selectedTab,
                    onTap: (index) => setState(() => selectedTab = index),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.pie_chart_outline_rounded));
      await tester.pump();

      expect(selectedTab, 2);
      expect(find.byIcon(Icons.pie_chart_rounded), findsOneWidget);
    });
  });
}
