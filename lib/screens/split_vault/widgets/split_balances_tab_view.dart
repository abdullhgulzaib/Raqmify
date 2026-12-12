import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/phone_normalizer.dart';
import '../../../core/widgets/raqmify_motion.dart';
import '../../../core/widgets/raqmify_refresh_indicator.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/net_settlement_model.dart';
import '../../../providers/split_provider.dart';
import 'settle_amount_sheet.dart';
import 'settlement_proof_modal.dart';

enum StatCardSemantic { neutral, owe, receive }

class SplitBalancesTabView extends StatefulWidget {
  final SplitProvider splitProvider;
  final String currentUserId;
  final bool isMasked;
  final String? groupName;

  const SplitBalancesTabView({
    super.key,
    required this.splitProvider,
    required this.currentUserId,
    required this.isMasked,
    this.groupName,
  });

  @override
  State<SplitBalancesTabView> createState() => _SplitBalancesTabViewState();
}

class _SplitBalancesTabViewState extends State<SplitBalancesTabView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _wasSettled = false;
  int _settledTransitionKey = 0;
  final Map<String, bool> _expandedPayments = {};

  bool _isUserSettled(SplitProvider provider, String userId) {
    return provider.netSettlements
        .where((s) => s.fromUserId == userId || s.toUserId == userId)
        .isEmpty;
  }

  @override
  void initState() {
    super.initState();
    _wasSettled = _isUserSettled(widget.splitProvider, widget.currentUserId);
  }

  @override
  void didUpdateWidget(covariant SplitBalancesTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isCurrentlySettled = _isUserSettled(widget.splitProvider, widget.currentUserId);

    if (!_wasSettled && isCurrentlySettled) {
      // Transition from outstanding debts to settled: increment key so animation plays once
      setState(() {
        _settledTransitionKey++;
        _wasSettled = true;
      });
    } else if (!isCurrentlySettled) {
      _wasSettled = false;
    }
  }
  Future<void> _sendWhatsAppReminder({
    required String debtorName,
    required String debtorId,
    required double amount,
    String rawPhone = '',
    String groupName = '',
  }) async {
    final phoneDigits = normalizePhoneToInternationalDigits(rawPhone);
    final groupText = groupName.isNotEmpty ? ' for $groupName' : '';
    final message =
        'Hi $debtorName, a friendly reminder to settle Rs ${amount.toStringAsFixed(2)}$groupText on Raqmify.';

    // Call POST /api/splitvault/nudge (fire and forget)
    unawaited(widget.splitProvider.sendNudge(
      debtorId: debtorId,
      amount: amount,
      groupName: groupName,
    ));

    bool opened = false;

    // (a) Try direct WhatsApp URI
    try {
      final directUri = Uri.parse(buildWhatsAppDirectUrl(phoneDigits, message));
      opened = await launchUrl(directUri, mode: LaunchMode.externalApplication);
    } catch (_) {}

    // (b) Try web wa.me URL
    if (!opened) {
      try {
        final webUri = Uri.parse(buildWhatsAppWebUrl(phoneDigits, message));
        opened = await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }

    // (c) Fallback: Copy message action
    if (!opened && mounted) {
      final palette = AppPalette.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Could not open WhatsApp.'),
          action: SnackBarAction(
            label: 'Copy message',
            textColor: palette.primary,
            onPressed: () {
              Clipboard.setData(ClipboardData(text: message));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reminder copied to clipboard.')),
              );
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final palette = AppPalette.of(context);
    final splitProvider = widget.splitProvider;
    final currentUserId = widget.currentUserId;
    final isMasked = widget.isMasked;

    // Server-computed net settlements filtered to current user
    final allNetSettlements = splitProvider.netSettlements;
    final userNetDebts = allNetSettlements
        .where((s) => s.fromUserId == currentUserId || s.toUserId == currentUserId)
        .toList();

    final double amountYouOwe = allNetSettlements
        .where((s) => s.fromUserId == currentUserId)
        .fold(0.0, (sum, s) => sum + s.amount);

    final double amountYoureOwed = allNetSettlements
        .where((s) => s.toUserId == currentUserId)
        .fold(0.0, (sum, s) => sum + s.amount);

    final pendingSettlementsToVerify = splitProvider.pendingSettlementsToVerify;

    return RaqmifyRefreshIndicator(
      onRefresh: () => splitProvider.fetchGroupsAndData(currentUserId: currentUserId),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          kContentBottomInset + 40 + MediaQuery.of(context).padding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 4 Analytics Stat Cards
            GridView.count(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                _buildStatCard(
                  context: context,
                  title: 'Active Groups',
                  value: '${splitProvider.activeGroupsCount}',
                  subtitle: 'Total groups you belong to',
                  icon: AppIcons.groups,
                  semantic: StatCardSemantic.neutral,
                ),
                _buildStatCard(
                  context: context,
                  title: 'Total Shared Spend',
                  value: CurrencyFormatter.format(splitProvider.totalSharedSpend, isMasked: isMasked),
                  subtitle: 'All shared expenses',
                  icon: AppIcons.wallet,
                  semantic: StatCardSemantic.neutral,
                ),
                _buildStatCard(
                  context: context,
                  title: 'Amount You Owe',
                  value: CurrencyFormatter.format(amountYouOwe, isMasked: isMasked),
                  subtitle: '${allNetSettlements.where((s) => s.fromUserId == currentUserId).length} net debts due',
                  icon: Icons.arrow_outward_rounded,
                  semantic: StatCardSemantic.owe,
                ),
                _buildStatCard(
                  context: context,
                  title: "Amount You're Owed",
                  value: CurrencyFormatter.format(amountYoureOwed, isMasked: isMasked),
                  subtitle: '${pendingSettlementsToVerify.length} settlements to review',
                  icon: Icons.south_west_rounded,
                  semantic: StatCardSemantic.receive,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Pending Net Settlement Proofs for Creditor
            if (pendingSettlementsToVerify.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.goldSoft,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: palette.goldBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.pending_actions_rounded, color: palette.gold, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Pending Settlements to Review (${pendingSettlementsToVerify.length})',
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: palette.goldText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...pendingSettlementsToVerify.map((settlement) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${settlement.fromUserName} • Rs ${settlement.amount.toStringAsFixed(2)}',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: palette.text,
                                    ),
                                  ),
                                  Text(
                                    '${settlement.proof?.method ?? "Easypaisa"} • TID: ${settlement.proof?.transactionId.isNotEmpty == true ? settlement.proof!.transactionId : "Attached"}',
                                    style: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () {
                                final matchingNet = allNetSettlements
                                    .where((n) =>
                                        n.fromUserId == settlement.fromUser &&
                                        n.toUserId == settlement.toUser)
                                    .firstOrNull;
                                SettlementProofModal.showReviewNetSettlement(
                                  context: context,
                                  settlement: settlement,
                                  currentUserId: currentUserId,
                                  currentNetBalance: matchingNet?.amount,
                                );
                              },
                              child: const Text('Review', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Simplified Net Balances Header
            Row(
              children: [
                Icon(
                  Icons.balance_rounded,
                  color: palette.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Simplified Net Balances',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Net Debts List from Server or Skeleton
            if (widget.splitProvider.isLoading && userNetDebts.isEmpty)
              const Column(
                children: [
                  SkeletonBalanceTile(),
                  SizedBox(height: 12),
                  SkeletonBalanceTile(),
                ],
              )
            else if (userNetDebts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      RaqmifySuccess(
                        key: ValueKey('settled_$_settledTransitionKey'),
                        size: 88,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'You are all settled',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: palette.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'No outstanding balances in your groups.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: palette.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: userNetDebts.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final net = userNetDebts[i];
                  final isDebtor = net.fromUserId == currentUserId;
                  final isCreditor = net.toUserId == currentUserId;

                  final cardBg = isDebtor ? palette.goldSoft : palette.card;
                  final cardBorder = Border.all(
                    color: isDebtor
                        ? palette.goldBorder
                        : (isCreditor
                            ? palette.primary
                            : palette.border),
                    width: isDebtor || isCreditor ? 1.5 : 1.0,
                  );

                  final hasPartialProgress = net.paidSoFar > 0.004;
                  final progressDenominator = net.originalAmount > 0
                      ? net.originalAmount
                      : (net.paidSoFar + net.amount);
                  final progressRatio = progressDenominator > 0
                      ? (net.paidSoFar / progressDenominator).clamp(0.0, 1.0)
                      : 0.0;

                  final pairKey = '${net.fromUserId}_${net.toUserId}';
                  final pairSettlements = splitProvider.settlements
                      .where((s) =>
                          (s.fromUser == net.fromUserId && s.toUser == net.toUserId) ||
                          (s.fromUser == net.toUserId && s.toUser == net.fromUserId))
                      .toList()
                    ..sort((a, b) {
                      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                      return bTime.compareTo(aTime);
                    });
                  final paymentsExpanded = _expandedPayments[pairKey] ?? false;

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: cardBorder,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: palette.tealSoft,
                              child: Text(
                                (isDebtor ? net.toUser : net.fromUser).isNotEmpty
                                    ? (isDebtor ? net.toUser : net.fromUser)[0].toUpperCase()
                                    : '?',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  color: palette.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      style: GoogleFonts.outfit(
                                        fontSize: 14,
                                        color: palette.text,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: isDebtor ? 'You' : net.fromUser,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: isDebtor ? palette.goldText : palette.text,
                                          ),
                                        ),
                                        const TextSpan(text: ' owe '),
                                        TextSpan(
                                          text: isCreditor ? 'You' : net.toUser,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: isCreditor ? palette.primary : palette.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    isDebtor ? 'You need to pay' : (isCreditor ? 'To be received' : 'Mutual balance'),
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isDebtor
                                          ? palette.goldText
                                          : (isCreditor ? palette.primary : palette.secondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  CurrencyFormatter.format(net.amount, isMasked: isMasked),
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: isDebtor ? palette.text : palette.primary,
                                  ),
                                ),
                                if (hasPartialProgress)
                                  Text(
                                    'remaining',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: palette.secondary,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),

                        if (hasPartialProgress) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progressRatio,
                              minHeight: 5,
                              backgroundColor: palette.border,
                              valueColor: AlwaysStoppedAnimation<Color>(palette.primary),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: palette.tealSoft,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: palette.primary.withValues(alpha: 0.25)),
                                ),
                                child: Text(
                                  'Paid ${CurrencyFormatter.format(net.paidSoFar, isMasked: isMasked)} so far',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Action Buttons Row
                        if (isDebtor || isCreditor) ...[
                          const SizedBox(height: 10),
                          const Divider(height: 1),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                // Debtor Actions
                                if (isDebtor) ...[
                                  if (net.hasPendingSettlement)
                                    StatusChip.underReview(
                                      label:
                                          'Waiting for ${net.toUser} to verify ${CurrencyFormatter.format(net.pendingSettlementAmount ?? net.amount, isMasked: isMasked)}',
                                    )
                                  else
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      onPressed: () async {
                                        final chosenAmount = await showSettleAmountSheet(
                                          context,
                                          creditorName: net.toUser,
                                          netBalance: net.amount,
                                        );
                                        if (chosenAmount == null || !context.mounted) return;
                                        SettlementProofModal.showSubmitNetSettlementProof(
                                          context: context,
                                          toUserId: net.toUserId,
                                          creditorName: net.toUser,
                                          amount: chosenAmount,
                                          totalNetBalance: net.amount,
                                          currentUserId: currentUserId,
                                        );
                                      },
                                      icon: const Icon(AppIcons.receipt, size: 15),
                                      label: Text(
                                        'Settle Balance',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],

                                // Creditor Actions (Review & WhatsApp Reminder strictly for creditor)
                                if (isCreditor) ...[
                                  if (net.hasPendingSettlement)
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      onPressed: () {
                                        final pendingItem = pendingSettlementsToVerify
                                            .where((s) => s.fromUser == net.fromUserId)
                                            .firstOrNull;
                                        if (pendingItem != null) {
                                          SettlementProofModal.showReviewNetSettlement(
                                            context: context,
                                            settlement: pendingItem,
                                            currentUserId: currentUserId,
                                            currentNetBalance: net.amount,
                                          );
                                        } else if (net.pendingSettlementId != null) {
                                          final matched = splitProvider.settlements
                                              .where((s) => s.id == net.pendingSettlementId)
                                              .firstOrNull;
                                          if (matched != null) {
                                            SettlementProofModal.showReviewNetSettlement(
                                              context: context,
                                              settlement: matched,
                                              currentUserId: currentUserId,
                                              currentNetBalance: net.amount,
                                            );
                                          }
                                        }
                                      },
                                      icon: const Icon(Icons.rate_review_rounded, size: 15),
                                      label: Text(
                                        'Review Proof',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: palette.primary,
                                      side: BorderSide(color: palette.borderStrong),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    onPressed: () {
                                      String resolvedGroupName = widget.groupName ?? '';
                                      if (resolvedGroupName.isEmpty && net.breakdown.isNotEmpty) {
                                        final expId = net.breakdown.first.expenseId;
                                        final matchedExp = widget.splitProvider.groupExpenses
                                            .where((e) => e.id == expId)
                                            .firstOrNull;
                                        if (matchedExp != null && matchedExp.groupName.isNotEmpty) {
                                          resolvedGroupName = matchedExp.groupName;
                                        }
                                      }
                                      if (resolvedGroupName.isEmpty && widget.splitProvider.groups.isNotEmpty) {
                                        resolvedGroupName = widget.splitProvider.groups.first.name;
                                      }

                                      _sendWhatsAppReminder(
                                        debtorName: net.fromUser,
                                        debtorId: net.fromUserId,
                                        amount: net.amount,
                                        rawPhone: net.fromUserPhone,
                                        groupName: resolvedGroupName,
                                      );
                                    },
                                    icon: Icon(Icons.chat_bubble_outline_rounded, size: 15, color: palette.primary),
                                    label: Text(
                                      'Remind on WhatsApp',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: palette.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        // Expandable Pair Payments History
                        if (pairSettlements.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Divider(height: 1),
                          InkWell(
                            onTap: () {
                              setState(() {
                                _expandedPayments[pairKey] = !paymentsExpanded;
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Payments (${pairSettlements.length})',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: palette.secondary,
                                    ),
                                  ),
                                  Icon(
                                    paymentsExpanded
                                        ? Icons.expand_less_rounded
                                        : Icons.expand_more_rounded,
                                    size: 18,
                                    color: palette.secondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (paymentsExpanded)
                            ...pairSettlements.map((SettlementModel s) {
                              final dateStr = s.createdAt != null
                                  ? DateFormat('MMM d, yyyy').format(s.createdAt!)
                                  : '';
                              final methodStr = s.proof?.method.isNotEmpty == true
                                  ? s.proof!.method
                                  : 'Payment';
                              final metaText = dateStr.isNotEmpty
                                  ? '$methodStr • $dateStr'
                                  : methodStr;
                              final chipStatus =
                                  s.status == 'UnderReview' ? 'Pending' : s.status;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            CurrencyFormatter.format(s.amount, isMasked: isMasked),
                                            style: GoogleFonts.outfit(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: palette.text,
                                            ),
                                          ),
                                          Text(
                                            metaText,
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                              color: palette.secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusChip.fromStatus(chipStatus, compact: true),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required StatCardSemantic semantic,
  }) {
    final palette = AppPalette.of(context);

    final Color cardBg;
    final Border? cardBorder;
    final Color titleColor;
    final Color valColor;
    final Color subtitleColor;
    final Color iconColor;

    switch (semantic) {
      case StatCardSemantic.receive:
        // Primary emerald treatment with onPrimary text where surface is filled
        cardBg = palette.primary;
        cardBorder = null;
        titleColor = palette.onPrimary.withValues(alpha: 0.85);
        valColor = palette.onPrimary;
        subtitleColor = palette.onPrimary.withValues(alpha: 0.75);
        iconColor = palette.onPrimary;
        break;
      case StatCardSemantic.owe:
        // Gold rule 1: goldSoft fill + goldBorder border + goldText
        cardBg = palette.goldSoft;
        cardBorder = Border.all(color: palette.goldBorder, width: 1.5);
        titleColor = palette.goldText;
        valColor = palette.text;
        subtitleColor = palette.secondary;
        iconColor = palette.gold;
        break;
      case StatCardSemantic.neutral:
        // Plain card
        cardBg = palette.card;
        cardBorder = Border.all(color: palette.border);
        titleColor = palette.secondary;
        valColor = palette.text;
        subtitleColor = palette.secondary;
        iconColor = palette.secondary;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: cardBorder,
        boxShadow: [
          BoxShadow(
            color: palette.scrim.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, size: 20, color: iconColor),
            ],
          ),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valColor,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}
