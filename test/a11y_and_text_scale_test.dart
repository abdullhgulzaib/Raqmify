import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raqmify/core/theme/app_theme.dart';
import 'package:raqmify/models/user_model.dart';
import 'package:raqmify/providers/auth_provider.dart';
import 'package:raqmify/providers/expense_provider.dart';
import 'package:raqmify/providers/notification_provider.dart';
import 'package:raqmify/providers/split_provider.dart';
import 'package:raqmify/providers/theme_provider.dart';
import 'package:raqmify/screens/dashboard/widgets/dashboard_balance_card.dart';
import 'package:raqmify/screens/dashboard/widgets/dashboard_header.dart';
import 'package:raqmify/screens/expenses/expenses_tab.dart';
import 'package:raqmify/screens/settings/settings_tab.dart';
import 'package:raqmify/screens/split_vault/split_vault_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildAppWrapper({
    required Widget child,
    TextScaler textScaler = TextScaler.noScaling,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ExpenseProvider()),
        ChangeNotifierProvider(create: (_) => SplitProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        builder: (context, widget) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: textScaler,
              size: const Size(400, 900),
            ),
            child: widget!,
          );
        },
        home: child,
      ),
    );
  }

  group('Module 9: Accessibility Touch Targets and Semantics Audit', () {
    testWidgets('DashboardHeader notification bell and profile have >= 48x48 touch targets and semantics',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        buildAppWrapper(
          child: Scaffold(
            body: DashboardHeader(
              user: UserModel(id: 'u1', name: 'Rana Ali', email: 'rana@test.com'),
              hasUnreadNotifications: true,
              unreadCount: 3,
              onProfileTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bellFinder = find.byTooltip('Notifications (3 unread)');
      expect(bellFinder, findsOneWidget);
      final bellSize = tester.getSize(bellFinder);
      expect(bellSize.width, greaterThanOrEqualTo(48.0));
      expect(bellSize.height, greaterThanOrEqualTo(48.0));
      expect(find.bySemanticsLabel('Notifications, 3 unread'), findsOneWidget);

      final profileFinder = find.byTooltip('Account menu');
      expect(profileFinder, findsOneWidget);
      final profileSize = tester.getSize(profileFinder);
      expect(profileSize.width, greaterThanOrEqualTo(48.0));
      expect(profileSize.height, greaterThanOrEqualTo(48.0));
      expect(find.bySemanticsLabel('Account menu'), findsOneWidget);

      handle.dispose();
    });

    testWidgets('DashboardBalanceCard eye toggle has >= 48x48 touch target and semantics',
        (tester) async {
      await tester.pumpWidget(
        buildAppWrapper(
          child: Scaffold(
            body: DashboardBalanceCard(
              monthTotal: 25000,
              dynamicDailyAvg: 833.3,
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

      final eyeFinder = find.byTooltip('Hide balances');
      expect(eyeFinder, findsOneWidget);
      final eyeSize = tester.getSize(eyeFinder);
      expect(eyeSize.width, greaterThanOrEqualTo(48.0));
      expect(eyeSize.height, greaterThanOrEqualTo(48.0));
      expect(find.bySemanticsLabel('Balances visible'), findsOneWidget);
    });
  });

  group('Module 9: Text Scale 1.5x to 2.0x Audit (No Overflows)', () {
    void assertNoException(WidgetTester tester) {
      expect(tester.takeException(), isNull);
    }

    testWidgets('Dashboard components render without layout overflow at 1.5x text scale',
        (tester) async {
      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(1.5),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DashboardHeader(
                    user: UserModel(id: 'u1', name: 'Rana Ali', email: 'rana@test.com'),
                    hasUnreadNotifications: false,
                    unreadCount: 0,
                    onProfileTap: () {},
                  ),
                  const SizedBox(height: 16),
                  DashboardBalanceCard(
                    monthTotal: 25000,
                    dynamicDailyAvg: 833.3,
                    isPrivacyMasked: false,
                    onToggleMask: () {},
                    onAddExpense: () {},
                    onSplitBill: () {},
                    onAnalytics: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);
    });

    testWidgets('Dashboard components render without layout overflow at 2.0x text scale',
        (tester) async {
      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(2.0),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DashboardHeader(
                    user: UserModel(id: 'u1', name: 'Rana Ali', email: 'rana@test.com'),
                    hasUnreadNotifications: true,
                    unreadCount: 5,
                    onProfileTap: () {},
                  ),
                  const SizedBox(height: 16),
                  DashboardBalanceCard(
                    monthTotal: 25000,
                    dynamicDailyAvg: 833.3,
                    isPrivacyMasked: true,
                    onToggleMask: () {},
                    onAddExpense: () {},
                    onSplitBill: () {},
                    onAnalytics: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);
    });

    testWidgets('SettingsTab renders without layout overflow at 1.5x and 2.0x text scale in Dark Mode',
        (tester) async {
      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(1.5),
          themeMode: ThemeMode.dark,
          child: const SettingsTab(),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);

      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(2.0),
          themeMode: ThemeMode.dark,
          child: const SettingsTab(),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);
    });

    testWidgets('ExpensesTab renders without layout overflow at 1.5x and 2.0x text scale',
        (tester) async {
      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(1.5),
          child: const ExpensesTab(),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);

      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(2.0),
          child: const ExpensesTab(),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);
    });

    testWidgets('SplitVaultTab renders without layout overflow at 1.5x and 2.0x text scale in Dark Mode',
        (tester) async {
      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(1.5),
          themeMode: ThemeMode.dark,
          child: const SplitVaultTab(),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);

      await tester.pumpWidget(
        buildAppWrapper(
          textScaler: const TextScaler.linear(2.0),
          themeMode: ThemeMode.dark,
          child: const SplitVaultTab(),
        ),
      );
      await tester.pumpAndSettle();
      assertNoException(tester);
    });
  });
}
