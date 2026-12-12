import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_icons.dart';
import '../../core/network/result.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/pdf_generator.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/confirm_delete_sheet.dart';
import '../../core/widgets/raqmify_action.dart';
import '../../core/widgets/raqmify_motion.dart';
import '../../core/widgets/raqmify_refresh_indicator.dart';
import '../../core/widgets/skeleton.dart';
import '../../models/expense_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../auth/widgets/security_verification_modal.dart';
import '../dashboard/widgets/add_expense_bottom_sheet.dart';

class ExpensesTab extends StatefulWidget {
  final Future<bool> Function(BuildContext)? verifyDeletionOverride;

  const ExpensesTab({
    super.key,
    this.verifyDeletionOverride,
  });

  @override
  State<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<ExpensesTab> {
  static const String _kSwipeHintKey = 'hint_swipe_delete';
  final _searchController = TextEditingController();
  bool _cacheBannerDismissed = false;
  bool _swipeHintDismissed = true;

  @override
  void initState() {
    super.initState();
    _loadSwipeHintState();
  }

  Future<void> _loadSwipeHintState() async {
    final prefs = await SharedPreferences.getInstance();
    final dismissed = prefs.getBool(_kSwipeHintKey) ?? false;
    if (mounted && dismissed != _swipeHintDismissed) {
      setState(() => _swipeHintDismissed = dismissed);
    }
  }

  Future<void> _dismissSwipeHint() async {
    setState(() => _swipeHintDismissed = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSwipeHintKey, true);
  }

  final List<String> _categories = [
    'All',
    'Food',
    'Housing',
    'Transportation',
    'Groceries',
    'Bills',
    'Education',
    'Health',
    'Shopping',
    'Entertainment',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'housing':
      case 'rent':
        return Icons.home_rounded;
      case 'transportation':
      case 'travel':
        return Icons.directions_bus_rounded;
      case 'groceries':
        return Icons.shopping_basket_rounded;
      case 'bills':
      case 'utilities':
        return Icons.receipt_long_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'health':
        return Icons.medical_services_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'entertainment':
        return Icons.movie_creation_rounded;
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }

  Future<bool> _confirmTwoStepDelete(ExpenseModel exp, bool isMasked) async {
    final confirmed = await showConfirmDeleteSheet(
      context,
      title: exp.title,
      subtitle: 'This personal expense will be removed from your records.',
      amountText: CurrencyFormatter.format(exp.amount, isMasked: isMasked),
    );
    if (!confirmed || !mounted) return false;

    if (widget.verifyDeletionOverride != null) {
      return await widget.verifyDeletionOverride!(context);
    }
    return await SecurityVerificationModal.verify(
      context,
      title: 'Authorize Deletion',
      subtitle: 'Scan fingerprint or enter PIN to delete expense',
    );
  }

  Future<void> _performDeleteWithUndo(ExpenseModel exp) async {
    final provider = Provider.of<ExpenseProvider>(context, listen: false);
    Result<void>? deleteResult;
    final ok = await runWithRise(
      context,
      () async {
        deleteResult = await provider.deleteExpense(exp.id);
        return deleteResult is Success;
      },
      message: 'Deleting expense',
      showSuccess: false,
    );

    if (mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final palette = AppPalette.of(context);
      messenger.clearSnackBars();
      if (ok) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Deleted "${exp.title}"',
              style: TextStyle(color: palette.text, fontWeight: FontWeight.w500),
            ),
            backgroundColor: palette.card,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            dismissDirection: DismissDirection.horizontal,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: palette.border),
            ),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            action: SnackBarAction(
              label: 'Undo',
              textColor: palette.primary,
              onPressed: () {
                messenger.hideCurrentSnackBar();
                provider.restoreExpense(exp);
              },
            ),
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              deleteResult?.failureOrNull?.message ?? provider.errorMessage ?? 'Could not delete expense',
              style: TextStyle(color: palette.onPrimary),
            ),
            backgroundColor: palette.error,
          ),
        );
      }
    }
  }

  void _deleteExpenseWithUndo(ExpenseModel exp, {bool isMasked = false}) async {
    final ok = await _confirmTwoStepDelete(exp, isMasked);
    if (!ok || !mounted) return;
    await _performDeleteWithUndo(exp);
  }

  void _showExpenseDetail(ExpenseModel exp, bool isMasked) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final palette = AppPalette.of(ctx);
        final isLocked = exp.isGroupLinked;

        return Container(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.of(ctx).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: palette.elevated,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      exp.title,
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                  ),
                  if (!isLocked) ...[
                    IconButton(
                      icon: Icon(
                        Icons.edit_outlined,
                        color: palette.primary,
                      ),
                      tooltip: 'Edit Expense',
                      onPressed: () async {
                        final verified = await SecurityVerificationModal.verify(
                          ctx,
                          title: 'Authorize Edit',
                          subtitle: 'Scan fingerprint or enter PIN to edit expense',
                        );
                        if (!verified || !ctx.mounted) return;
                        Navigator.pop(ctx);
                        await AddExpenseBottomSheet.edit(ctx, exp);
                      },
                    ),
                    IconButton(
                      icon: Icon(AppIcons.trash, color: palette.error),
                      tooltip: 'Delete Expense',
                      onPressed: () {
                        Navigator.pop(ctx);
                        _deleteExpenseWithUndo(exp, isMasked: isMasked);
                      },
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                CurrencyFormatter.format(exp.amount, isMasked: isMasked),
                style: GoogleFonts.outfit(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: palette.primary,
                ),
              ),
              if (isLocked) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.tealSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 16, color: palette.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Managed in SplitVault. Delete the shared expense there.',
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: palette.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Divider(color: palette.border),
              const SizedBox(height: 12),
              _buildDetailRow('Category', exp.category, palette),
              const SizedBox(height: 8),
              _buildDetailRow('Date', DateFormat('dd MMMM yyyy, hh:mm a').format(exp.date), palette),
              const SizedBox(height: 8),
              _buildDetailRow('Payment Method', exp.paymentMethod, palette),
              if (exp.notes.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildDetailRow('Notes', exp.notes, palette),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text('Close', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  if (!isLocked) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: Text('Edit Expense', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          AddExpenseBottomSheet.edit(ctx, exp);
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value, AppPalette palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(fontSize: 14, color: palette.secondary),
        ),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: palette.text,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isMasked = authProvider.isPrivacyMasked;

    final filteredExpenses = expenseProvider.filteredExpenses;
    final totalFiltered = filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);
    final palette = AppPalette.of(context);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text(
          'Personal Expenses',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.picture_as_pdf_outlined,
              color: palette.primary,
            ),
            tooltip: 'Export PDF Statement',
            onPressed: () async {
              final verified = await SecurityVerificationModal.verify(
                context,
                title: 'Authorize Statement Export',
                subtitle: 'Scan fingerprint or enter PIN to export PDF',
              );
              if (!verified || !context.mounted) return;

              final expenses = expenseProvider.expenses;
              await PdfStatementGenerator.printOrShareStatement(
                context,
                expenses: expenses,
                userName: authProvider.currentUser?.name ?? 'Rana Abdullah',
                userEmail: authProvider.currentUser?.email ?? 'user@raqmify.app',
                periodName: DateFormat('MMMM yyyy').format(DateTime.now()),
              );
            },
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RaqmifyPrivacyMark(
                  revealed: !isMasked,
                  size: 28,
                ),
                const SizedBox(width: 6),
                Icon(
                  isMasked ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: isMasked ? palette.gold : palette.primary,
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
        ],
      ),
      body: Column(
        children: [
          // 1. Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => expenseProvider.setSearchQuery(val),
              style: TextStyle(color: palette.text),
              decoration: InputDecoration(
                hintText: 'Search expenses by name or notes...',
                prefixIcon: Icon(Icons.search_rounded, color: palette.secondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          expenseProvider.setSearchQuery('');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // 2. Category Filter Chips
          ShaderMask(
            shaderCallback: (Rect bounds) {
              return LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [palette.text, palette.text, Colors.transparent],
                stops: const [0.0, 0.90, 1.0],
              ).createShader(bounds);
            },
            blendMode: BlendMode.dstIn,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 20, right: 28, top: 8, bottom: 8),
              child: Row(
                children: _categories.map((cat) {
                  final isSelected = expenseProvider.selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (selected) {
                        expenseProvider.setSelectedCategory(selected ? cat : 'All');
                      },
                      selectedColor: palette.primary,
                      checkmarkColor: palette.onPrimary,
                      labelStyle: GoogleFonts.outfit(
                        color: isSelected ? palette.onPrimary : palette.text,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 13,
                      ),
                      backgroundColor: palette.card,
                      side: BorderSide(
                        color: isSelected ? palette.primary : palette.border,
                      ),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // 3. Filter Summary Bar
          if (expenseProvider.isSyncing && expenseProvider.expenses.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(alignment: Alignment.centerLeft, child: SyncStatusRow()),
            ),
          if (!_cacheBannerDismissed &&
              expenseProvider.lastSyncFailed &&
              expenseProvider.isFromCache)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OfflineCacheBanner(
                lastSyncedAt: expenseProvider.lastSyncedAt,
                onRetry: () {
                  setState(() => _cacheBannerDismissed = false);
                  unawaited(expenseProvider.fetchExpenses(refresh: true));
                },
                onDismiss: () => setState(() => _cacheBannerDismissed = true),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${filteredExpenses.length} Records Found',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Total: ${CurrencyFormatter.format(totalFiltered, isMasked: isMasked)}',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                  ),
                ),
              ],
            ),
          ),

          if (!_swipeHintDismissed && filteredExpenses.any((e) => !e.isGroupLinked))
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: palette.tealSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.swipe_right_rounded, size: 18, color: palette.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Swipe a row to the right to delete',
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: palette.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Dismiss hint',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      padding: EdgeInsets.zero,
                      icon: Icon(Icons.close_rounded, size: 16, color: palette.secondary),
                      onPressed: _dismissSwipeHint,
                    ),
                  ],
                ),
              ),
            ),

          // 4. Expenses List / Shimmer (U1)
          Expanded(
            child: RaqmifyRefreshIndicator(
              onRefresh: () async {
                if (!authProvider.isDemoUser) {
                  await expenseProvider.fetchExpenses();
                }
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: expenseProvider.isLoading && filteredExpenses.isEmpty
                    ? const SkeletonExpenseList(
                        key: ValueKey('skeleton_expense_list'),
                        itemCount: 7,
                      )
                    : filteredExpenses.isEmpty
                        ? ListView(
                            key: const ValueKey('empty_expense_list'),
                            padding: EdgeInsets.only(left: 20, right: 20, bottom: kContentBottomInset + MediaQuery.of(context).padding.bottom),
                            children: [
                              const SizedBox(height: 60),
                              AppEmptyState(
                                icon: Icons.search_off_rounded,
                                title: 'No matching expenses found',
                                message: 'Try adjusting your search query or filters, or tap + to record your first expense.',
                                actionLabel: 'Add Expense',
                                onAction: () => AddExpenseBottomSheet.show(context),
                              ),
                            ],
                          )
                        : ListView.separated(
                            key: const ValueKey('populated_expense_list'),
                            padding: EdgeInsets.only(left: 20, right: 20, top: 10, bottom: kContentBottomInset + MediaQuery.of(context).padding.bottom),
                            itemCount: filteredExpenses.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final exp = filteredExpenses[index];
                              final isSyncFailed = exp.syncStatus == 'failed';
                              final isSyncPending = exp.syncStatus == 'pending';
                              final isLocked = exp.isGroupLinked;

                              final rowCard = InkWell(
                                onTap: () => _showExpenseDetail(exp, isMasked),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: palette.card,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSyncFailed
                                          ? palette.error.withValues(alpha: 0.45)
                                          : palette.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: palette.tealSoft,
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          _getCategoryIcon(exp.category),
                                          color: palette.primary,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    exp.title,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w600,
                                                      color: palette.text,
                                                    ),
                                                  ),
                                                ),
                                                if (isLocked) ...[
                                                  const SizedBox(width: 6),
                                                  Icon(
                                                    Icons.lock_outline_rounded,
                                                    size: 14,
                                                    color: palette.secondary,
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  DateFormat('dd MMM yyyy').format(exp.date),
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 12,
                                                    color: palette.secondary,
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: palette.inputFill,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    exp.paymentMethod,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.w500,
                                                      color: palette.secondary,
                                                    ),
                                                  ),
                                                ),
                                                if (isLocked)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: palette.tealSoft,
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      'Group expense',
                                                      style: GoogleFonts.outfit(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w600,
                                                        color: palette.primary,
                                                      ),
                                                    ),
                                                  ),
                                                // S5: Sync status badge
                                                if (isSyncFailed)
                                                  InkWell(
                                                    onTap: () {
                                                      expenseProvider.retrySync(exp.id);
                                                      ScaffoldMessenger.of(context).showSnackBar(
                                                        const SnackBar(
                                                          content: Text('Retrying sync...'),
                                                          duration: Duration(seconds: 1),
                                                        ),
                                                      );
                                                    },
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: palette.error.withValues(alpha: 0.14),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.sync_problem_rounded, size: 12, color: palette.error),
                                                          const SizedBox(width: 3),
                                                          Text(
                                                            'Retry',
                                                            style: GoogleFonts.outfit(
                                                              fontSize: 12,
                                                              fontWeight: FontWeight.w700,
                                                              color: palette.error,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  )
                                                else if (isSyncPending)
                                                  Icon(AppIcons.time, size: 12, color: palette.gold),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        CurrencyFormatter.format(exp.amount, isMasked: isMasked),
                                        style: GoogleFonts.outfit(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: palette.text,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );

                              return AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                transitionBuilder: (child, animation) => FadeTransition(
                                  opacity: animation,
                                  child: SizeTransition(
                                    sizeFactor: animation,
                                    child: child,
                                  ),
                                ),
                                child: KeyedSubtree(
                                  key: ValueKey(exp.id),
                                  child: isLocked
                                      ? rowCard
                                      : Semantics(
                                          customSemanticsActions: {
                                            const CustomSemanticsAction(label: 'Delete'): () =>
                                                _deleteExpenseWithUndo(exp, isMasked: isMasked),
                                          },
                                          child: Dismissible(
                                            key: Key(exp.id),
                                            direction: DismissDirection.startToEnd,
                                            dismissThresholds: const {
                                              DismissDirection.startToEnd: 0.4,
                                            },
                                            onUpdate: (details) {
                                              if (details.reached && !details.previousReached) {
                                                unawaited(HapticFeedback.selectionClick());
                                              }
                                            },
                                            confirmDismiss: (_) => _confirmTwoStepDelete(exp, isMasked),
                                            background: Container(
                                              alignment: Alignment.centerLeft,
                                              padding: const EdgeInsets.only(left: 20),
                                              decoration: BoxDecoration(
                                                color: palette.error,
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(AppIcons.trash, color: palette.onPrimary),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'Delete',
                                                    style: GoogleFonts.outfit(
                                                      color: palette.onPrimary,
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            onDismissed: (_) => _performDeleteWithUndo(exp),
                                            child: rowCard,
                                          ),
                                        ),
                                ),
                              );
                            },
                    ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
