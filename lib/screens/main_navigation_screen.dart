import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/services/app_update_service.dart';
import '../core/services/push_notification_service.dart';
import '../core/theme/app_palette.dart';
import '../core/widgets/app_update_sheet.dart';
import '../core/widgets/glass_nav_bar.dart';
import '../providers/auth_provider.dart';
import '../providers/expense_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/split_provider.dart';
import '../providers/theme_provider.dart';
import 'auth/widgets/security_verification_modal.dart';
import 'dashboard/dashboard_tab.dart';
import 'dashboard/widgets/add_expense_bottom_sheet.dart';
import 'expenses/expenses_tab.dart';
import 'analytics/analytics_tab.dart';
import 'split_vault/split_vault_tab.dart';
import 'split_vault/widgets/create_split_expense_bottom_sheet.dart';
import 'settings/settings_tab.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  Timer? _splitVaultPollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isAuthenticated && !auth.isDemoUser) {
        unawaited(auth.validateSessionInBackground());
        final userId = auth.currentUser?.id;
        final expProvider = Provider.of<ExpenseProvider>(context, listen: false);
        final splitProvider = Provider.of<SplitProvider>(context, listen: false);

        if (userId != null && userId.isNotEmpty) {
          await Future.wait([
            if (expProvider.expenses.isEmpty) expProvider.loadFromCache(userId),
            if (splitProvider.groups.isEmpty && splitProvider.groupExpenses.isEmpty)
              splitProvider.loadFromCache(userId),
          ]);
        }

        if (!mounted) return;
        if (!expProvider.isLoading && !expProvider.isSyncing) {
          unawaited(expProvider.fetchExpenses(userId: userId));
        }
        if (!splitProvider.isLoading && !splitProvider.isSyncing) {
          unawaited(splitProvider.fetchGroupsAndData(currentUserId: userId));
        }

        // Sync FCM token & attach live foreground/tap handlers
        final pushService = PushNotificationService();
        unawaited(pushService.syncOnAuthenticated());
        pushService.attachUiHandlers(
          onForegroundMessage: () {
            if (!mounted) return;
            final uid = Provider.of<AuthProvider>(context, listen: false).currentUser?.id;
            unawaited(Provider.of<NotificationProvider>(context, listen: false).fetchNotifications());
            unawaited(
              Provider.of<SplitProvider>(context, listen: false).fetchGroupsAndData(
                silent: true,
                currentUserId: uid,
              ),
            );
          },
          onNotificationTap: (_) {
            if (!mounted) return;
            _onTabTapped(3); // Open SplitVault tab for split/payment alerts
            unawaited(Provider.of<NotificationProvider>(context, listen: false).fetchNotifications());
          },
        );

        // Silent background check for a newer GitHub Release APK (once per session)
        unawaited(
          AppUpdateService().checkForUpdate().then((updateInfo) {
            if (updateInfo != null && mounted) {
              showAppUpdateSheet(context, updateInfo);
            }
          }),
        );
      }
    });
  }

  @override
  void dispose() {
    PushNotificationService().detachUiHandlers();
    WidgetsBinding.instance.removeObserver(this);
    _stopSplitVaultPolling();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.isAuthenticated && !auth.isDemoUser) {
        Provider.of<SplitProvider>(context, listen: false).fetchGroupsAndData(
          silent: true,
          currentUserId: auth.currentUser?.id,
        );
      }
      if (_currentIndex == 3) {
        _startSplitVaultPolling();
      }
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _stopSplitVaultPolling();
    }
  }

  void _startSplitVaultPolling() {
    _stopSplitVaultPolling();
    _splitVaultPollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final splitProvider = Provider.of<SplitProvider>(context, listen: false);
      if (auth.isAuthenticated && !auth.isDemoUser && !splitProvider.isLoading) {
        splitProvider.fetchGroupsAndData(
          silent: true,
          currentUserId: auth.currentUser?.id,
        );
      }
    });
  }

  void _stopSplitVaultPolling() {
    _splitVaultPollTimer?.cancel();
    _splitVaultPollTimer = null;
  }

  void _onTabTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (index == 1) {
      // Switched to Expenses tab: refresh personal expenses
      if (auth.isAuthenticated && !auth.isDemoUser) {
        Provider.of<ExpenseProvider>(context, listen: false).fetchExpenses();
      }
      _stopSplitVaultPolling();
    } else if (index == 3) {
      // Switched to SplitVault tab: fetch immediately and start 30s polling
      if (auth.isAuthenticated && !auth.isDemoUser) {
        final splitProvider = Provider.of<SplitProvider>(context, listen: false);
        if (!splitProvider.isLoading) {
          splitProvider.fetchGroupsAndData(
            silent: true,
            currentUserId: auth.currentUser?.id,
          );
        }
      }
      _startSplitVaultPolling();
    } else {
      _stopSplitVaultPolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    final List<Widget> screens = [
      DashboardTab(
        onNavigateToExpenses: () => setState(() => _currentIndex = 1),
        onNavigateToSplit: () => setState(() => _currentIndex = 3),
        onNavigateToSettings: () => setState(() => _currentIndex = 4),
      ),
      const ExpensesTab(),
      const AnalyticsTab(),
      const SplitVaultTab(),
      const SettingsTab(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      // Decoupled Context-Aware Floating Action Button on Bottom-Right
      floatingActionButton: _buildFloatingActionButton(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      // Floating Emerald Glass Bar
      bottomNavigationBar: GlassNavBar(
        style: GlassNavStyle.emerald,
        reduceTransparency: themeProvider.reduceTransparency,
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        items: const [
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
        ],
      ),
    );
  }

  Widget? _buildFloatingActionButton() {
    // Hide FAB on Settings tab so it doesn't obstruct export and security buttons
    if (_currentIndex == 4) {
      return null;
    }
    final palette = AppPalette.of(context);
    // For SplitVaultTab (index 3), show dedicated single "Split Expense" extended FAB with split icon.
    // There is no separate or overlapping + button.
    if (_currentIndex == 3) {
      return FloatingActionButton.extended(
        onPressed: () async {
          await HapticFeedback.lightImpact();
          if (!mounted) return;
          final authProvider = Provider.of<AuthProvider>(context, listen: false);
          if (authProvider.isPrivacyMasked && authProvider.hasPin) {
            final verified = await SecurityVerificationModal.verify(
              context,
              title: 'Authorize Split Bill',
              subtitle: 'Scan fingerprint or enter PIN to continue',
            );
            if (!verified || !mounted) return;
            await authProvider.togglePrivacyMask(force: true);
          }
          if (!mounted) return;
          await CreateSplitExpenseBottomSheet.show(context);
        },
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        icon: const Icon(Icons.call_split_rounded),
        label: Text(
          'Split Expense',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
      );
    }
    return Semantics(
      label: 'Add expense',
      button: true,
      child: GestureDetector(
        onTap: () async {
          await HapticFeedback.lightImpact();

          if (!mounted) return;
          final authProvider = Provider.of<AuthProvider>(context, listen: false);

          // If Privacy Vault is locked/masked, verify once to unlock
          if (authProvider.isPrivacyMasked && authProvider.hasPin) {
            final verified = await SecurityVerificationModal.verify(
              context,
              title: 'Authorize New Expense',
              subtitle: 'Scan fingerprint or enter PIN to continue',
            );
            if (!verified || !mounted) return;
            // Unlock privacy vault so subsequent expense additions don't prompt PIN repeatedly
            await authProvider.togglePrivacyMask(force: true);
          }

          if (!mounted) return;
          await AddExpenseBottomSheet.show(context);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.primary,
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.add_rounded, // Always + icon as requested
              color: palette.onPrimary,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}
