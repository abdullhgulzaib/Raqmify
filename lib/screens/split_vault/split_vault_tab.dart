import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_icons.dart';
import '../../core/network/result.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/raqmify_action.dart';
import '../../core/widgets/raqmify_motion.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/split_provider.dart';
import '../auth/widgets/security_verification_modal.dart';
import 'widgets/create_split_expense_bottom_sheet.dart';
import 'widgets/split_activity_tab_view.dart';
import 'widgets/split_balances_tab_view.dart';
import 'widgets/split_groups_tab_view.dart';

class SplitVaultTab extends StatefulWidget {
  const SplitVaultTab({super.key});

  @override
  State<SplitVaultTab> createState() => _SplitVaultTabState();
}

class _SplitVaultTabState extends State<SplitVaultTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showCreateSplitExpenseSheet([String? preselectedGroupId]) {
    CreateSplitExpenseBottomSheet.show(context, preselectedGroupId: preselectedGroupId);
  }

  void _showJoinGroupDialog() {
    final codeController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final dialogBg = isDark ? const Color(0xFF1B2422) : Colors.white;
        final textColor = isDark ? Colors.white : AppColors.darkInk;
        final inputBg = isDark ? const Color(0xFF24322F) : AppColors.surfaceSubtle;

        return AlertDialog(
          backgroundColor: dialogBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Join Living Group',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: textColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter the 8-character group invite code shared by your flatmate or roommates.',
                style: GoogleFonts.outfit(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                style: TextStyle(color: textColor, letterSpacing: 1.5, fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  hintText: 'e.g. 2345ABCD',
                  hintStyle: const TextStyle(letterSpacing: 0, fontWeight: FontWeight.normal),
                  prefixIcon: const Icon(Icons.vpn_key_rounded, color: AppColors.deepEmerald),
                  filled: true,
                  fillColor: inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.deepEmerald,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final code = codeController.text.trim().toUpperCase();
                if (code.isNotEmpty) {
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  final user = auth.currentUser;
                  if (user == null || user.id.isEmpty) {
                    if (kReleaseMode || !auth.isDemoUser) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please sign in to join a group.')),
                      );
                      return;
                    }
                  }
                  final currentUserId = (user?.id.isNotEmpty == true)
                      ? user!.id
                      : (kDebugMode ? 'demo_user_101' : '');
                  final currentUserName = user?.name ?? 'User';
                  final currentUserEmail = user?.email ?? '';

                  Result<GroupModel>? result;
                  final ok = await runWithRise(
                    ctx,
                    () async {
                      result = await Provider.of<SplitProvider>(context, listen: false).joinGroupByInviteCode(
                        inviteCode: code,
                        userId: currentUserId,
                        userName: currentUserName,
                        userEmail: currentUserEmail,
                      );
                      return result is Success;
                    },
                    message: 'Joining group',
                    showSuccess: true,
                  );
                  final success = ok && (result is Success);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    final palette = AppPalette.of(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          success ? 'Joined group with code $code!' : 'Group code not found or invalid format.',
                          style: TextStyle(
                            color: success ? palette.text : Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        backgroundColor: success ? palette.card : palette.error,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: success ? palette.border : palette.error),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
              child: const Text('Join Group'),
            ),
          ],
        );
      },
    );
  }

  void _showCreateGroupDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    String category = 'Hostel';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final dialogBg = isDark ? const Color(0xFF1B2422) : Colors.white;
          final textColor = isDark ? Colors.white : AppColors.darkInk;
          final inputBg = isDark ? const Color(0xFF24322F) : AppColors.surfaceSubtle;

          return AlertDialog(
            backgroundColor: dialogBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              'Create Split Group',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: textColor),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Group Name (e.g. Hostel Room 304)',
                    hintStyle: GoogleFonts.outfit(color: AppColors.textMuted, fontSize: 13),
                    prefixIcon: const Icon(AppIcons.groups, color: AppColors.deepEmerald),
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Description (e.g. Shared grocery & rent)',
                    hintStyle: GoogleFonts.outfit(color: AppColors.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.notes_rounded, color: AppColors.deepEmerald),
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  dropdownColor: dialogBg,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: inputBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: ['Hostel', 'Trip', 'Flat', 'Event'].map((c) {
                    return DropdownMenuItem(
                      value: c,
                      child: Text(c, style: TextStyle(color: textColor)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => category = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.deepEmerald,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final name = nameController.text.trim();
                  if (name.isNotEmpty) {
                    final auth = Provider.of<AuthProvider>(context, listen: false);
                    final user = auth.currentUser;
                    if (user == null || user.id.isEmpty) {
                      if (kReleaseMode) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please sign in to create a group.')),
                        );
                        return;
                      }
                    }
                    final currentUserId = (user?.id.isNotEmpty == true)
                        ? user!.id
                        : (kDebugMode && auth.isDemoUser ? 'demo_user_101' : '');
                    final currentUserName = user?.name.isNotEmpty == true ? user!.name : 'Living Group';
                    await runWithRise(
                      ctx,
                      () async {
                        final res = await Provider.of<SplitProvider>(context, listen: false).createGroup(
                          name: name,
                          description: descController.text.trim(),
                          category: category,
                          currentUserId: currentUserId,
                          currentUserName: currentUserName,
                        );
                        return res is Success;
                      },
                      message: 'Creating group',
                      showSuccess: true,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final splitProvider = Provider.of<SplitProvider>(context);

    final currentUserId = authProvider.currentUser?.id ??
        (kDebugMode && authProvider.isDemoUser ? 'demo_user_101' : '');
    final isMasked = authProvider.isPrivacyMasked;
    final palette = AppPalette.of(context);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text(
          'Split Vault',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RaqmifyPrivacyMark(
                  revealed: !isMasked,
                  size: 24,
                ),
                const SizedBox(width: 6),
                Icon(
                  isMasked ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                ),
              ],
            ),
            tooltip: 'Toggle privacy mask',
            onPressed: () async {
              if (isMasked && authProvider.hasPin) {
                final verified = await SecurityVerificationModal.verify(
                  context,
                  title: 'Unlock Privacy Vault',
                  subtitle: 'Scan fingerprint or enter PIN to reveal balance',
                );
                if (verified) {
                  unawaited(HapticFeedback.selectionClick());
                  await authProvider.togglePrivacyMask(force: true);
                }
              } else {
                unawaited(HapticFeedback.selectionClick());
                await authProvider.togglePrivacyMask();
              }
            },
          ),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.deepEmerald,
          labelColor: AppColors.deepEmerald,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w700, fontSize: 13),
          unselectedLabelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w500, fontSize: 13),
          tabs: const [
            Tab(text: 'Balances', icon: Icon(Icons.balance_rounded, size: 18)),
            Tab(text: 'Groups', icon: Icon(AppIcons.groups, size: 18)),
            Tab(text: 'Activity', icon: Icon(Icons.history_rounded, size: 18)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          SplitBalancesTabView(
            splitProvider: splitProvider,
            currentUserId: currentUserId,
            isMasked: isMasked,
          ),
          SplitGroupsTabView(
            groups: splitProvider.groups,
            currentUserId: currentUserId,
            onJoinGroup: _showJoinGroupDialog,
            onCreateGroup: _showCreateGroupDialog,
          ),
          SplitActivityTabView(
            splitProvider: splitProvider,
            currentUserId: currentUserId,
            isMasked: isMasked,
            onCreateExpense: () => _showCreateSplitExpenseSheet(),
          ),
        ],
      ),
    );
  }
}
