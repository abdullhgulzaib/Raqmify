import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/network/result.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/raqmify_action.dart';
import '../../../core/widgets/raqmify_refresh_indicator.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/split_expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/split_provider.dart';
import '../../auth/widgets/security_verification_modal.dart';
import 'settlement_proof_modal.dart';

class SplitActivityTabView extends StatefulWidget {
  final SplitProvider splitProvider;
  final String currentUserId;
  final bool isMasked;
  final VoidCallback onCreateExpense;

  const SplitActivityTabView({
    super.key,
    required this.splitProvider,
    required this.currentUserId,
    required this.isMasked,
    required this.onCreateExpense,
  });

  @override
  State<SplitActivityTabView> createState() => _SplitActivityTabViewState();
}

class _SplitActivityTabViewState extends State<SplitActivityTabView> {
  String _selectedGroupId = 'all';
  final Map<String, bool> _expandedExpenses = {};

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'groceries':
        return Icons.shopping_basket_rounded;
      case 'utilities':
        return Icons.bolt_rounded;
      case 'housing':
      case 'rent':
        return Icons.home_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  void _deleteExpenseWithUndo(SplitExpenseModel expense) async {
    final verified = await SecurityVerificationModal.verify(
      context,
      title: 'Authorize Expense Deletion',
      subtitle: 'Scan fingerprint or enter PIN to delete shared expense',
    );
    if (!verified || !mounted) return;

    final provider = widget.splitProvider;
    Result<void>? deleteResult;
    final ok = await runWithRise(
      context,
      () async {
        deleteResult = await provider.deleteSplitExpense(expense.id);
        return deleteResult is Success;
      },
      message: 'Deleting expense',
      showSuccess: false,
    );

    if (mounted) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      if (ok) {
        // Refresh personal expenses list and dashboard
        unawaited(Provider.of<ExpenseProvider>(context, listen: false).fetchExpenses());

        final palette = AppPalette.of(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Expense "${expense.title}" deleted.',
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
                provider.restoreSplitExpense(expense);
              },
            ),
          ),
        );
      } else {
        final palette = AppPalette.of(context);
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

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final splitProvider = widget.splitProvider;
    final groups = splitProvider.groups;
    final expenses = splitProvider.getExpensesForGroup(_selectedGroupId);

    return RaqmifyRefreshIndicator(
      onRefresh: () => splitProvider.fetchGroupsAndData(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          kContentBottomInset + 24 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips
          if (groups.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All Activity'),
                    selected: _selectedGroupId == 'all',
                    selectedColor: palette.primary,
                    backgroundColor: palette.inputFill,
                    labelStyle: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: _selectedGroupId == 'all' ? FontWeight.w700 : FontWeight.w500,
                      color: _selectedGroupId == 'all'
                          ? palette.onPrimary
                          : palette.text,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    onSelected: (val) {
                      if (val) setState(() => _selectedGroupId = 'all');
                    },
                  ),
                  const SizedBox(width: 8),
                  ...groups.map((g) {
                    final isSel = _selectedGroupId == g.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(g.name),
                        selected: isSel,
                        selectedColor: palette.primary,
                        backgroundColor: palette.inputFill,
                        labelStyle: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                          color: isSel
                              ? palette.onPrimary
                              : palette.text,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        onSelected: (val) {
                          if (val) setState(() => _selectedGroupId = g.id);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Expenses List or Empty State or Skeleton
          if (widget.splitProvider.isLoading && expenses.isEmpty)
            ListView.separated(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 5,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => const SkeletonExpenseTile(),
            )
          else if (expenses.isEmpty)
            AppEmptyState(
              icon: AppIcons.receipt,
              title: 'No Split Expenses Recorded',
              message: 'Shared expenses added by you or group members will appear here in chronological order.',
              actionLabel: 'Add Split Expense',
              onAction: widget.onCreateExpense,
            )
          else
            ListView.separated(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: expenses.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (ctx, idx) {
                final expense = expenses[idx];
                final isExpanded = _expandedExpenses[expense.id] ?? false;
                final isPayer = expense.paidByUserId == widget.currentUserId;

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
                    key: ValueKey(expense.id),
                    child: Container(
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: palette.border,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.scrim.withValues(alpha: 0.14),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header Row
                      InkWell(
                        onTap: () {
                          setState(() {
                            _expandedExpenses[expense.id] = !isExpanded;
                          });
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: palette.tealSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _getCategoryIcon(expense.category),
                                  color: palette.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      expense.title,
                                      style: GoogleFonts.outfit(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: palette.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${isPayer ? "You paid" : "${expense.paidByName} paid"}  •  ${DateFormat('MMM d, yyyy').format(expense.date)}',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: palette.secondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyFormatter.format(expense.totalAmount, isMasked: widget.isMasked),
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: palette.primary,
                                    ),
                                  ),
                                  Icon(
                                    isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                    size: 18,
                                    color: palette.secondary,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Expanded breakdown
                      if (isExpanded) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                if (expense.notes.isNotEmpty) ...[
                                  Text(
                                    'Note: ${expense.notes}',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: palette.secondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                Text(
                                  'Split Breakdown (${expense.splitType})',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: palette.secondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...expense.splits.map((s) {
                                  final isUserShare = s.userId == widget.currentUserId;
                                  final canSubmitProof = isUserShare && !isPayer && s.status == 'Unpaid';
                                  final canReviewProof = isPayer && !isUserShare && s.status == 'UnderReview';

                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    isUserShare ? '${s.name} (You)' : s.name,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 13,
                                                      fontWeight: isUserShare ? FontWeight.w700 : FontWeight.w500,
                                                      color: palette.text,
                                                    ),
                                                  ),
                                                  if (s.proofTid != null && s.proofTid!.isNotEmpty)
                                                    Text(
                                                      'TID: ${s.proofTid}',
                                                      style: GoogleFonts.outfit(
                                                        fontSize: 12,
                                                        color: palette.goldText,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Row(
                                              children: [
                                                Text(
                                                  CurrencyFormatter.format(s.amount, isMasked: widget.isMasked),
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w700,
                                                    color: palette.text,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                StatusChip.fromStatus(s.status, compact: true),
                                              ],
                                            ),
                                          ],
                                        ),
                                        if (canSubmitProof || canReviewProof) ...[
                                          const SizedBox(height: 4),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: canSubmitProof
                                                ? InkWell(
                                                    onTap: () {
                                                      SettlementProofModal.showSubmitProof(
                                                        context: context,
                                                        expenseId: expense.id,
                                                        expenseTitle: expense.title,
                                                        creditorName: expense.paidByName,
                                                        amount: s.amount,
                                                        userId: widget.currentUserId,
                                                      );
                                                    },
                                                    borderRadius: BorderRadius.circular(6),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: palette.tealSoft,
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        'Submit Proof TID',
                                                        style: GoogleFonts.outfit(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w700,
                                                          color: palette.primary,
                                                        ),
                                                      ),
                                                    ),
                                                  )
                                                : InkWell(
                                                    onTap: () {
                                                      SettlementProofModal.showReviewProof(
                                                        context: context,
                                                        expense: expense,
                                                        share: s,
                                                      );
                                                    },
                                                    borderRadius: BorderRadius.circular(6),
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: palette.goldSoft,
                                                        border: Border.all(color: palette.goldBorder),
                                                        borderRadius: BorderRadius.circular(6),
                                                      ),
                                                      child: Text(
                                                        'Review Proof',
                                                        style: GoogleFonts.outfit(
                                                          fontSize: 12,
                                                          fontWeight: FontWeight.w700,
                                                          color: palette.goldText,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                }),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => _deleteExpenseWithUndo(expense),
                                    icon: Icon(AppIcons.trash, size: 14, color: palette.error),
                                    label: Text(
                                      'Delete Expense',
                                      style: TextStyle(color: palette.error, fontSize: 12),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
            },
          ),
        ],
      ),
    ),
  );
  }
}
