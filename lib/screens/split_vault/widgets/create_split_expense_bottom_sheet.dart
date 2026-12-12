import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/logic/money.dart';
import '../../../core/logic/split_calculator.dart';
import '../../../core/logic/split_validation.dart';
import '../../../core/network/result.dart';
import '../../../core/utils/money_input_formatter.dart';
import '../../../core/widgets/raqmify_motion.dart';
import '../../../models/group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/split_provider.dart';
import 'participant_share_tile.dart';
import 'split_type_selector.dart';

class CreateSplitExpenseBottomSheet extends StatefulWidget {
  final String? preselectedGroupId;

  const CreateSplitExpenseBottomSheet({
    super.key,
    this.preselectedGroupId,
  });

  static Future<void> show(BuildContext context, {String? preselectedGroupId}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateSplitExpenseBottomSheet(preselectedGroupId: preselectedGroupId),
    );
  }

  @override
  State<CreateSplitExpenseBottomSheet> createState() => _CreateSplitExpenseBottomSheetState();
}

class _CreateSplitExpenseBottomSheetState extends State<CreateSplitExpenseBottomSheet> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  final List<String> _categories = [
    'Food',
    'Groceries',
    'Utilities',
    'Housing',
    'Transport',
    'Entertainment',
    'Other',
  ];
  String _selectedCategory = 'Food';
  String _splitType = 'Equal'; // 'Equal' | 'Custom' | 'Percentage'

  String? _selectedGroupId;
  List<ParticipantSplitItem> _participants = [];
  bool _userCustomizedSelection = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final groups = splitProvider.groups;
    if (widget.preselectedGroupId != null && groups.any((g) => g.id == widget.preselectedGroupId)) {
      _selectedGroupId = widget.preselectedGroupId;
    } else if (groups.isNotEmpty) {
      _selectedGroupId = groups.first.id;
    }

    _initParticipantsForGroup(_selectedGroupId, authProvider);
  }

  void _initParticipantsForGroup(String? groupId, AuthProvider auth) {
    for (final p in _participants) {
      p.dispose();
    }
    _participants = [];

    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final user = auth.currentUser;
    if (user == null || user.id.isEmpty) {
      if (kReleaseMode) {
        // Block action in release builds if user is not authenticated
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to create split expenses.')),
        );
        Navigator.pop(context);
        return;
      }
    }
    final currentUserId = (user?.id.isNotEmpty == true)
        ? user!.id
        : (kDebugMode && auth.isDemoUser ? 'demo_user_101' : '');
    final currentUserName = user?.name.isNotEmpty == true ? user!.name : 'You';

    final defaultSelected = _splitType != 'Custom';
    _userCustomizedSelection = false;

    // Payer (Current User)
    _participants.add(
      ParticipantSplitItem(
        userId: currentUserId,
        name: '$currentUserName (You)',
        email: user?.email ?? '',
        isCurrentUser: true,
        selected: defaultSelected,
        amount: 0.0,
        percentage: defaultSelected ? 100.0 : 0.0,
      ),
    );

    // Group Members
    if (groupId != null) {
      final grp = splitProvider.groups.firstWhere(
        (g) => g.id == groupId,
        orElse: () => GroupModel(
          id: '',
          name: '',
          createdBy: '',
          inviteCode: '',
          members: [],
          createdAt: DateTime.now(),
        ),
      );

      for (final m in grp.members) {
        if (m.userId.isEmpty) {
          debugPrint('[CreateSplit] Skipping member ${m.name} because userId is empty');
          continue;
        }
        if (m.userId != currentUserId && m.name.isNotEmpty) {
          _participants.add(
            ParticipantSplitItem(
              userId: m.userId,
              name: m.name,
              email: m.email,
              isCurrentUser: false,
              selected: defaultSelected,
              amount: 0.0,
              percentage: 0.0,
            ),
          );
        }
      }
    }

    _recalculateSplits();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    for (final p in _participants) {
      p.dispose();
    }
    super.dispose();
  }

  double _parseTotalAmount() {
    final cleaned = _amountController.text.replaceAll(',', '').trim();
    return double.tryParse(cleaned) ?? 0.0;
  }

  Money _calculateExactTotal() {
    var totalPaisa = 0;
    for (final p in _participants) {
      if (p.selected && p.amount > 0) {
        totalPaisa += Money.fromRupees(p.amount).paisa;
      }
    }
    return Money.fromPaisa(totalPaisa);
  }

  void _recalculateSplits() {
    final total = _parseTotalAmount();
    final selectedParticipants = _participants.where((p) => p.selected).toList();

    if (_splitType == 'Equal') {
      if (selectedParticipants.isEmpty || total <= 0) {
        for (final p in _participants) {
          p.amount = 0.0;
          p.percentage = 0.0;
          p.amountController.text = '0';
        }
        return;
      }

      final shares = SplitCalculator.calculateEqualSplit(
        total: Money.fromRupees(total),
        participantIds: selectedParticipants.map((p) => p.userId).toList(),
      );

      final splitPct = 100.0 / selectedParticipants.length;

      for (final p in _participants) {
        if (!p.selected) {
          p.amount = 0.0;
          p.percentage = 0.0;
          p.amountController.text = '0';
        } else {
          final amt = shares[p.userId]?.inRupees ?? 0.0;
          p.amount = amt;
          p.percentage = splitPct;
          p.amountController.text = amt.toStringAsFixed(0);
        }
      }
    } else if (_splitType == 'Percentage') {
      final splitPct = selectedParticipants.isNotEmpty ? (100.0 / selectedParticipants.length) : 0.0;
      final pctMap = <String, double>{};
      for (final p in _participants) {
        if (!p.selected) {
          p.amount = 0.0;
          p.percentage = 0.0;
          p.pctController.text = '0';
          p.amountController.text = '0';
        } else {
          if (p.percentage <= 0) {
            p.percentage = splitPct;
            p.pctController.text = splitPct.toStringAsFixed(1);
          }
          pctMap[p.userId] = p.percentage;
        }
      }

      if (total > 0 && pctMap.isNotEmpty) {
        try {
          final shares = SplitCalculator.calculatePercentageSplit(
            total: Money.fromRupees(total),
            percentages: pctMap,
          );
          for (final p in _participants) {
            if (p.selected) {
              final amt = shares[p.userId]?.inRupees ?? 0.0;
              p.amount = amt;
              p.amountController.text = amt.toStringAsFixed(0);
            }
          }
        } catch (_) {}
      }
    }
    // Custom (Exact) mode: no automatic payer remainder; each selected row keeps its own amount.
  }

  void _onTotalAmountChanged(String val) {
    setState(() {
      _errorMessage = null;
      _recalculateSplits();
    });
  }

  void _onSplitTypeChanged(String type) {
    if (type == _splitType) return;
    final previousType = _splitType;

    setState(() {
      if (previousType == 'Custom' && (type == 'Equal' || type == 'Percentage')) {
        // Prefill total with calculated Exact total so nothing is lost
        final calc = _calculateExactTotal();
        if (calc.isPositive) {
          _amountController.text = calc.format(showPrefix: false);
        }
      } else if (type == 'Custom') {
        if (!_userCustomizedSelection && _parseTotalAmount() <= 0) {
          // Fresh switch to Exact before entering anything: start unselected and empty
          for (final p in _participants) {
            p.selected = false;
            p.amount = 0.0;
            p.amountController.clear();
          }
        } else {
          // Keep ticked rows; clear '0' placeholders so users can type cleanly
          for (final p in _participants) {
            if (!p.selected || p.amount <= 0) {
              p.amount = 0.0;
              p.amountController.clear();
            } else {
              p.amountController.text = Money.fromRupees(p.amount).format(showPrefix: false);
            }
          }
        }
      }

      _splitType = type;
      _errorMessage = null;
      _recalculateSplits();
    });
  }

  void _toggleParticipant(int index) {
    setState(() {
      _userCustomizedSelection = true;
      final item = _participants[index];
      item.selected = !item.selected;
      if (_splitType == 'Custom' && !item.selected) {
        item.amount = 0.0;
        item.amountController.clear();
      }
      _errorMessage = null;
      _recalculateSplits();
    });
  }

  void _showAddRoommateDialog() {
    final nameCtl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Add Roommate to Split',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: nameCtl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Usman, Hamza',
            prefixIcon: Icon(Icons.person_add_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final name = nameCtl.text.trim();
              if (name.isNotEmpty) {
                setState(() {
                  _participants.add(
                    ParticipantSplitItem(
                      userId: 'roommate_${DateTime.now().millisecondsSinceEpoch}',
                      name: name,
                      isCurrentUser: false,
                      selected: true,
                    ),
                  );
                  _recalculateSplits();
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitSplit() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Please enter an expense title.');
      return;
    }

    final splitProvider = Provider.of<SplitProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user == null || user.id.isEmpty) {
      if (kReleaseMode) {
        setState(() => _errorMessage = 'Please sign in to create a split expense.');
        return;
      }
    }
    final currentUserId = (user?.id.isNotEmpty == true)
        ? user!.id
        : (kDebugMode && authProvider.isDemoUser ? 'demo_user_101' : '');
    final currentUserName = user?.name.isNotEmpty == true ? user!.name : 'You';

    final activeParticipants = _participants.where((p) => p.selected).toList();
    final typedTotal = _parseTotalAmount();

    final validation = validateSplitInput(
      splitType: _splitType,
      typedTotal: _splitType == 'Custom' ? null : Money.fromRupees(typedTotal),
      participants: activeParticipants
          .map(
            (p) => ParticipantInput(
              userId: p.userId,
              name: p.name,
              amount: Money.fromRupees(p.amount),
              percentage: p.percentage,
            ),
          )
          .toList(),
      payerId: currentUserId,
    );

    if (!validation.isValid) {
      setState(() => _errorMessage = validation.error);
      return;
    }

    // Verify all active participants have valid non-empty user IDs
    for (final p in activeParticipants) {
      if (p.userId.isEmpty) {
        setState(() => _errorMessage = 'Participant "${p.name}" has an unresolved ID. Please refresh the group.');
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    String groupName = 'Split Group';
    if (_selectedGroupId != null) {
      final grp = splitProvider.groups.where((g) => g.id == _selectedGroupId).firstOrNull;
      if (grp != null) groupName = grp.name;
    }

    final payload = validation.shares.map((share) {
      return {
        'userId': share.userId,
        'user': share.userId,
        'name': share.name,
        'amount': share.amount.inRupees,
        'percentage': share.percentage,
      };
    }).toList();

    final result = await splitProvider.createSplitExpense(
      title: title,
      totalAmount: validation.total.inRupees,
      category: _selectedCategory,
      groupId: _selectedGroupId ?? '',
      groupName: groupName,
      splitType: _splitType,
      paidByUserId: currentUserId,
      paidByName: currentUserName,
      notes: _notesController.text.trim(),
      participants: payload,
    );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (result is Success) {
        unawaited(HapticFeedback.lightImpact());
        Navigator.pop(context);
        final palette = AppPalette.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Split expense "$title" created successfully!',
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
      } else {
        final err = (result as Failure).failure.message;
        setState(() => _errorMessage = err.isNotEmpty ? err : 'Failed to create split expense. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final splitProvider = Provider.of<SplitProvider>(context);
    final groups = splitProvider.groups;
    final total = _parseTotalAmount();
    final activeParticipants = _participants.where((p) => p.selected).toList();

    return Container(
      decoration: BoxDecoration(
        color: palette.elevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.borderStrong,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: palette.tealSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.call_split_rounded, color: palette.primary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Create Split Expense',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: Icon(Icons.close_rounded, color: palette.secondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Group selector if groups exist
                if (groups.isNotEmpty) ...[
                  Text(
                    'Select Group',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedGroupId,
                    dropdownColor: palette.elevated,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: palette.text,
                    ),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.group_rounded, size: 20),
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: groups.map((g) {
                      return DropdownMenuItem(
                        value: g.id,
                        child: Text(
                          g.name,
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: palette.text,
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedGroupId = val;
                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          _initParticipantsForGroup(val, auth);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                ],

                // Expense Title
                Text(
                  'Expense Title',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _titleController,
                  style: TextStyle(color: palette.text),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Weekly Ration, Biryani, Electricity Bill',
                    prefixIcon: Icon(Icons.receipt_long_rounded, size: 20),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
                const SizedBox(height: 14),

                // Total Amount (PKR) — hidden in Exact ('Custom') mode where total is auto-summed
                if (_splitType != 'Custom') ...[
                  Text(
                    'Total Amount (PKR)',
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      MoneyInputFormatter(),
                    ],
                    onChanged: _onTotalAmountChanged,
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                    decoration: InputDecoration(
                      prefixText: 'Rs ',
                      prefixStyle: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: palette.secondary,
                      ),
                      hintText: '0',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Category Chips
                Text(
                  'Category',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 8),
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
                    padding: const EdgeInsets.only(right: 24),
                    child: Row(
                      children: _categories.map((c) {
                        final isSel = c == _selectedCategory;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            label: Text(c),
                            checkmarkColor: palette.onPrimary,
                            labelStyle: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                              color: isSel ? palette.onPrimary : palette.text,
                            ),
                            selected: isSel,
                            selectedColor: palette.primary,
                            backgroundColor: palette.card,
                            side: BorderSide(
                              color: isSel ? palette.primary : palette.border,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            onSelected: (val) {
                              if (val) setState(() => _selectedCategory = c);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Split Mode Segmented Selector (Extracted Widget)
                Text(
                  'Split Mode',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.text,
                  ),
                ),
                const SizedBox(height: 8),
                SplitTypeSelector(
                  selectedType: _splitType,
                  onTypeChanged: _onSplitTypeChanged,
                ),
                const SizedBox(height: 18),

                // Participants Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Participants (${activeParticipants.length}/${_participants.length})',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.text,
                      ),
                    ),
                    if (_selectedGroupId == null)
                      TextButton.icon(
                        onPressed: _showAddRoommateDialog,
                        icon: Icon(Icons.person_add_alt_1_rounded, size: 16, color: palette.primary),
                        label: Text(
                          '+ Add Person',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                if (_splitType == 'Custom') ...[
                  Text(
                    'Enter what each person owes you. The total is calculated automatically.',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      color: palette.secondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Participants List (Extracted Tile Widget)
                ListView.separated(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _participants.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final p = _participants[idx];
                    return ParticipantShareTile(
                      participant: p,
                      splitType: _splitType,
                      totalAmount: total,
                      onToggle: () => _toggleParticipant(idx),
                      onAmountChanged: (val) {
                        setState(() {
                          p.amount = MoneyInputFormatter.parseDouble(val);
                          _errorMessage = null;
                        });
                      },
                      onPercentageChanged: (val) {
                        setState(() {
                          final pct = double.tryParse(val.trim()) ?? 0.0;
                          p.percentage = pct;
                          p.amount = (total * pct) / 100.0;
                          p.amountController.text = p.amount.toStringAsFixed(0);
                          _errorMessage = null;
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Exact mode live calculated total summary row
                if (_splitType == 'Custom') ...[
                  Builder(
                    builder: (context) {
                      final calcTotal = _calculateExactTotal();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: palette.tealSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.primary.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total: ${calcTotal.format()} (calculated)',
                              style: GoogleFonts.outfit(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                            Icon(Icons.calculate_outlined, size: 18, color: palette.primary),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ] else if (total > 0) ...[
                  Builder(
                    builder: (context) {
                      final allocatedSum = activeParticipants.fold<double>(0.0, (sum, p) => sum + p.amount);
                      final diff = total - allocatedSum;
                      final isMatched = diff.abs() <= 1.5;
                      final isRemaining = diff > 1.5;

                      final pillBg = isMatched
                          ? palette.tealSoft
                          : isRemaining
                              ? palette.goldSoft
                              : palette.error.withValues(alpha: 0.14);
                      final pillBorder = isMatched
                          ? palette.primary.withValues(alpha: 0.35)
                          : isRemaining
                              ? palette.goldBorder
                              : palette.error.withValues(alpha: 0.35);
                      final pillColor = isMatched
                          ? palette.primary
                          : isRemaining
                              ? palette.goldText
                              : palette.error;
                      final pillIcon = isMatched
                          ? Icons.check_circle_outline_rounded
                          : isRemaining
                              ? Icons.info_outline_rounded
                              : Icons.warning_amber_rounded;
                      final pillText = isMatched
                          ? 'Allocated: Rs ${allocatedSum.toStringAsFixed(0)} (100% matched)'
                          : isRemaining
                              ? 'Allocated: Rs ${allocatedSum.toStringAsFixed(0)} of Rs ${total.toStringAsFixed(0)} (Rs ${diff.abs().toStringAsFixed(0)} remaining)'
                              : 'Allocated: Rs ${allocatedSum.toStringAsFixed(0)} of Rs ${total.toStringAsFixed(0)} (Rs ${diff.abs().toStringAsFixed(0)} over-allocated)';

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: pillBorder),
                        ),
                        child: Row(
                          children: [
                            Icon(pillIcon, size: 18, color: pillColor),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                pillText,
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: pillColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                ],

                // Error message if any
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: palette.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                // Notes / Remarks (Optional)
                TextField(
                  controller: _notesController,
                  style: TextStyle(color: palette.text),
                  decoration: const InputDecoration(
                    hintText: 'Add an optional note (e.g. Paid via Easypaisa)',
                    prefixIcon: Icon(Icons.notes_rounded, size: 18),
                    contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                const SizedBox(height: 18),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _isSubmitting ? null : _submitSplit,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSubmitting
                        ? const RaqmifyLoader(size: 20)
                        : Text(
                            'Split Expense Now',
                            style: GoogleFonts.outfit(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
