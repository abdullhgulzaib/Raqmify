// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_icons.dart';
import '../../core/network/result.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/pdf_generator.dart';
import '../../core/widgets/app_update_sheet.dart';
import '../../core/widgets/raqmify_action.dart';
import '../../core/widgets/raqmify_motion.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/split_provider.dart';
import '../../providers/theme_provider.dart';
import '../auth/login_screen.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  void _showSetPinDialog(BuildContext context) {
    final pinController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        final p = AppPalette.of(ctx);

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Set 4-Digit Privacy PIN',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: p.text),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter a 4-digit PIN to secure your sensitive balance and hostel debt calculations.',
                style: GoogleFonts.outfit(fontSize: 13, color: p.secondary),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                style: TextStyle(color: p.text, letterSpacing: 8, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  hintText: '••••',
                  prefixIcon: Icon(AppIcons.lock),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final pin = pinController.text.trim();
                if (pin.length == 4) {
                  Provider.of<AuthProvider>(context, listen: false).setPrivacyPin(pin);
                  Navigator.pop(ctx);
                  final palette = AppPalette.of(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Privacy PIN updated successfully!',
                        style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                      ),
                      backgroundColor: palette.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: palette.border),
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Save PIN'),
            ),
          ],
        );
      },
    );
  }

  void _showChangePasswordDialog(BuildContext context) {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final p = AppPalette.of(ctx);

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Change Account Password',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: p.text),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter your current password and choose a new password (at least 6 characters).',
                    style: GoogleFonts.outfit(fontSize: 13, color: p.secondary),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: currentController,
                    obscureText: obscureCurrent,
                    style: TextStyle(color: p.text),
                    decoration: InputDecoration(
                      labelText: 'Current Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: obscureCurrent ? 'Show password' : 'Hide password',
                        icon: Icon(
                          obscureCurrent
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setDialogState(() => obscureCurrent = !obscureCurrent),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newController,
                    obscureText: obscureNew,
                    style: TextStyle(color: p.text),
                    decoration: InputDecoration(
                      labelText: 'New Password',
                      prefixIcon: const Icon(Icons.key_rounded),
                      suffixIcon: IconButton(
                        tooltip: obscureNew ? 'Show password' : 'Hide password',
                        icon: Icon(
                          obscureNew
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmController,
                    obscureText: obscureConfirm,
                    style: TextStyle(color: p.text),
                    decoration: InputDecoration(
                      labelText: 'Confirm New Password',
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      suffixIcon: IconButton(
                        tooltip: obscureConfirm ? 'Show password' : 'Hide password',
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => setDialogState(() => obscureConfirm = !obscureConfirm),
                      ),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorText!,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final curr = currentController.text;
                  final next = newController.text;
                  final conf = confirmController.text;

                  if (curr.isEmpty || next.isEmpty) {
                    setDialogState(() {
                      errorText = 'Please enter both current and new password.';
                    });
                    return;
                  }
                  if (next.length < 6) {
                    setDialogState(() {
                      errorText = 'New password must be at least 6 characters.';
                    });
                    return;
                  }
                  if (next != conf) {
                    setDialogState(() {
                      errorText = 'New passwords do not match.';
                    });
                    return;
                  }

                  setDialogState(() => errorText = null);
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  Result<String>? res;

                  final ok = await runWithRise(
                    ctx,
                    () async {
                      res = await auth.changePassword(
                        currentPassword: curr,
                        newPassword: next,
                      );
                      return res?.isSuccess ?? false;
                    },
                    message: 'Updating password',
                    showSuccess: true,
                  );

                  if (!ctx.mounted) return;
                  if (ok && (res?.isSuccess ?? false)) {
                    Navigator.pop(ctx);
                    if (context.mounted) {
                      final palette = AppPalette.of(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            res?.dataOrNull ?? 'Password updated successfully.',
                            style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
                          ),
                          backgroundColor: palette.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: palette.border),
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } else {
                    setDialogState(() {
                      errorText = res?.failureOrNull?.message ?? 'Could not update password.';
                    });
                  }
                },
                child: const Text('Update Password'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _exportPdf(BuildContext context) async {
    final expenseProvider = Provider.of<ExpenseProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    await PdfStatementGenerator.printOrShareStatement(
      context,
      expenses: expenseProvider.expenses,
      userName: authProvider.currentUser?.name ?? 'Rana Abdullah',
      userEmail: authProvider.currentUser?.email ?? 'rana@hostel.edu.pk',
      periodName: DateFormat('MMMM yyyy').format(DateTime.now()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final palette = AppPalette.of(context);

    Widget iconTile(IconData icon) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: palette.tealSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: palette.primary, size: 20),
      );
    }

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text(
          'Settings & Vault',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: kContentBottomInset + 24 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. User Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: palette.tealSoft,
                    child: Text(
                      user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'R',
                      style: GoogleFonts.outfit(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: palette.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Rana Abdullah',
                          style: GoogleFonts.outfit(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                        Text(
                          user?.email ?? 'rana@hostel.edu.pk',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: palette.secondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: palette.tealSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Hostel Resident • PKR',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 2. Privacy & Security Section
            Text(
              'Security & Privacy Vault',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 12),

            Material(
              color: palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: palette.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: iconTile(AppIcons.lock),
                    title: Text(
                      '4-Digit Security PIN',
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: palette.text),
                    ),
                    subtitle: Text(
                      authProvider.hasPin ? 'PIN is active (••••)' : 'Not set (tap to set)',
                      style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                    ),
                    trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: palette.secondary),
                    onTap: () => _showSetPinDialog(context),
                  ),
                  Divider(height: 1, indent: 68, color: palette.border),
                  ListTile(
                    leading: iconTile(Icons.key_rounded),
                    title: Text(
                      'Change Account Password',
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: palette.text),
                    ),
                    subtitle: Text(
                      'Update your sign-in password',
                      style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                    ),
                    trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: palette.secondary),
                    onTap: () => _showChangePasswordDialog(context),
                  ),
                  Divider(height: 1, indent: 68, color: palette.border),
                  SwitchListTile(
                    secondary: iconTile(Icons.fingerprint_rounded),
                    title: Text(
                      'Biometric / Fingerprint Unlock',
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: palette.text),
                    ),
                    subtitle: Text(
                      'Unlock app with fingerprint sensor or device passcode',
                      style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                    ),
                    value: authProvider.isBiometricEnabled,
                    onChanged: (val) => authProvider.setBiometricEnabled(val),
                  ),
                  Divider(height: 1, indent: 68, color: palette.border),
                  SwitchListTile(
                    secondary: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.tealSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: RaqmifyPrivacyMark(
                          revealed: !authProvider.isPrivacyMasked,
                          size: 28,
                        ),
                      ),
                    ),
                    title: Text(
                      'Privacy Mode (Eye)',
                      style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: palette.text),
                    ),
                    subtitle: Text(
                      'Hide balances across all screens',
                      style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                    ),
                    value: authProvider.isPrivacyMasked,
                    onChanged: (_) async {
                      unawaited(HapticFeedback.selectionClick());
                      await authProvider.togglePrivacyMask();
                    },
                  ),
                  Divider(height: 1, indent: 68, color: palette.border),
                  _PushNotificationsTile(iconTile: iconTile),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Appearance & Theme Mode Section (U3)
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Material(
                      color: palette.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: palette.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          RadioListTile<ThemeMode>(
                            title: Text('System Default', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: palette.text)),
                            subtitle: Text('Follow operating system setting', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            value: ThemeMode.system,
                            groupValue: themeProvider.themeMode,
                            onChanged: (mode) => themeProvider.setThemeMode(mode!),
                          ),
                          Divider(height: 1, indent: 56, color: palette.border),
                          RadioListTile<ThemeMode>(
                            title: Text('Light Mode', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: palette.text)),
                            subtitle: Text('Crisp Off-white & Emerald', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            value: ThemeMode.light,
                            groupValue: themeProvider.themeMode,
                            onChanged: (mode) => themeProvider.setThemeMode(mode!),
                          ),
                          Divider(height: 1, indent: 56, color: palette.border),
                          RadioListTile<ThemeMode>(
                            title: Text('Dark Mode', style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: palette.text)),
                            subtitle: Text('Near-black (#101817) & Teal', style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary)),
                            value: ThemeMode.dark,
                            groupValue: themeProvider.themeMode,
                            onChanged: (mode) => themeProvider.setThemeMode(mode!),
                          ),
                          Divider(height: 1, indent: 16, endIndent: 16, color: palette.border),
                          SwitchListTile(
                            secondary: iconTile(Icons.blur_off_rounded),
                            title: Text(
                              'Reduce transparency',
                              style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: palette.text),
                            ),
                            subtitle: Text(
                              'Use solid emerald bar instead of frosted glass',
                              style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                            ),
                            value: themeProvider.reduceTransparency,
                            onChanged: (val) => themeProvider.setReduceTransparency(val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),

            // 3. Data & Export Lifecycle Section
            Text(
              'Data Lifecycle & Export',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 12),

            Material(
              color: palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: palette.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: iconTile(Icons.picture_as_pdf_rounded),
                title: Text(
                  'Generate PDF Statement',
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w600, color: palette.text),
                ),
                subtitle: Text(
                  'Formatted itemized statement with official header',
                  style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                ),
                trailing: Icon(Icons.download_rounded, color: palette.primary),
                onTap: () => _exportPdf(context),
              ),
            ),
            const SizedBox(height: 14),

            // Smart Retention Policy Notice Banner (Gold rule 3)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.goldSoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.goldBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: palette.gold,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '60-Day Smart Retention Policy',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: palette.goldText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'As specified in the system design, detailed daily transactions are archived after 60 days to optimize local storage and privacy. Generate monthly PDF statements for permanent recordkeeping.',
                          style: GoogleFonts.outfit(fontSize: 12, color: palette.text, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 4. About App
            Text(
              'About Application',
              style: GoogleFonts.outfit(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      iconTile(AppIcons.wallet),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Raqmify Mobile v1.0.0',
                              style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700, color: palette.text),
                            ),
                            Text(
                              '"Your money, your control."',
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                                color: palette.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Built for Mobile Computing Lab Final Evaluation.\nIncludes 4-Digit Privacy Vault, Dynamic Daily Averages, Pairwise Debt Simplification, Single TID Batch Settlement, and Local PDF Statement Export.',
                    style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Check for App Updates
            Material(
              color: palette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: palette.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: _CheckUpdatesTile(iconTile: iconTile),
            ),
            const SizedBox(height: 24),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: Icon(Icons.logout_rounded, color: palette.error),
                label: Text(
                  'Sign Out',
                  style: GoogleFonts.outfit(color: palette.error, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.error,
                  side: BorderSide(color: palette.error),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () async {
                  Provider.of<ExpenseProvider>(context, listen: false).clearData();
                  Provider.of<SplitProvider>(context, listen: false).clearData();
                  final notifProvider = Provider.of<NotificationProvider>(context, listen: false);
                  notifProvider.clearData();
                  await notifProvider.setActiveUser(null);
                  await authProvider.logout();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PushNotificationsTile extends StatefulWidget {
  final Widget Function(IconData icon) iconTile;

  const _PushNotificationsTile({required this.iconTile});

  @override
  State<_PushNotificationsTile> createState() => _PushNotificationsTileState();
}

class _PushNotificationsTileState extends State<_PushNotificationsTile> {
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    PushNotificationService().isPushEnabled().then((val) {
      if (mounted) {
        setState(() => _enabled = val);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SwitchListTile(
      secondary: widget.iconTile(Icons.notifications_active_outlined),
      title: Text(
        'Push Notifications',
        style: GoogleFonts.outfit(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: palette.text,
        ),
      ),
      subtitle: Text(
        'Alerts for splits, payment proofs, and balance reminders',
        style: GoogleFonts.outfit(
          fontSize: 12,
          color: palette.secondary,
        ),
      ),
      value: _enabled,
      onChanged: (val) async {
        unawaited(HapticFeedback.selectionClick());
        setState(() => _enabled = val);
        await PushNotificationService().setPushEnabled(val);
      },
    );
  }
}

class _CheckUpdatesTile extends StatefulWidget {
  final Widget Function(IconData icon) iconTile;

  const _CheckUpdatesTile({required this.iconTile});

  @override
  State<_CheckUpdatesTile> createState() => _CheckUpdatesTileState();
}

class _CheckUpdatesTileState extends State<_CheckUpdatesTile> {
  bool _checking = false;

  Future<void> _handleCheck() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final info = await AppUpdateService().checkForUpdate(ignoreDismissed: true);
      if (!mounted) return;
      if (info != null) {
        await showAppUpdateSheet(context, info);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You are on the latest version (v$kCurrentAppVersion).'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ListTile(
      leading: widget.iconTile(Icons.system_update_rounded),
      title: Text(
        'Check for Updates',
        style: GoogleFonts.outfit(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: palette.text,
        ),
      ),
      subtitle: Text(
        _checking ? 'Checking GitHub Releases...' : 'Installed version v$kCurrentAppVersion',
        style: GoogleFonts.outfit(
          fontSize: 12,
          color: palette.secondary,
        ),
      ),
      trailing: _checking
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.primary,
              ),
            )
          : Icon(Icons.arrow_forward_ios_rounded, size: 14, color: palette.secondary),
      onTap: _checking ? null : _handleCheck,
    );
  }
}
