import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/raqmify_motion.dart';
import '../../auth/widgets/security_verification_modal.dart';
import 'count_up_currency_text.dart';

const Color _heroInk = Colors.white; // brand-surface
const Color _heroInk90 = Color(0xE6FFFFFF); // brand-surface
const Color _heroInk85 = Color(0xD9FFFFFF); // brand-surface
const Color _heroInk75 = Color(0xBFFFFFFF); // brand-surface
const Color _heroPillBg = Color(0x1FFFFFFF); // brand-surface
const Color _heroPillBorder = Color(0x26FFFFFF); // brand-surface
const Color _heroBtnBg = Color(0x2EFFFFFF); // brand-surface
const Color _heroBtnBorder = Color(0x33FFFFFF); // brand-surface
const Color _heroTrendTeal = AppColors.teal; // brand-surface
const Color _heroShadow = AppColors.deepEmerald; // brand-surface

class DashboardBalanceCard extends StatelessWidget {
  final double monthTotal;
  final double dynamicDailyAvg;
  final bool isPrivacyMasked;
  final VoidCallback onToggleMask;
  final VoidCallback onAddExpense;
  final VoidCallback onSplitBill;
  final VoidCallback onAnalytics;

  const DashboardBalanceCard({
    super.key,
    required this.monthTotal,
    required this.dynamicDailyAvg,
    required this.isPrivacyMasked,
    required this.onToggleMask,
    required this.onAddExpense,
    required this.onSplitBill,
    required this.onAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppColors.emeraldGradient, // brand-surface
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _heroShadow.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Label & Privacy Mask Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL BALANCE',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.1,
                  color: _heroInk75,
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48), // U2
                tooltip: isPrivacyMasked ? 'Show balances' : 'Hide balances',
                icon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RaqmifyPrivacyMark(
                      revealed: !isPrivacyMasked,
                      size: 28,
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isPrivacyMasked ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                      color: isPrivacyMasked ? palette.gold : _heroInk85,
                      size: 20,
                    ),
                  ],
                ),
                onPressed: () async {
                  if (isPrivacyMasked) {
                    final verified = await SecurityVerificationModal.verify(
                      context,
                      title: 'Unmask Financials',
                      subtitle: 'Enter PIN to reveal balance details',
                    );
                    if (verified) {
                      unawaited(HapticFeedback.selectionClick());
                      onToggleMask();
                    }
                  } else {
                    unawaited(HapticFeedback.selectionClick());
                    onToggleMask();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: Spend Amount
          CountUpCurrencyText(
            amount: monthTotal,
            isMasked: isPrivacyMasked,
            style: GoogleFonts.outfit(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              color: _heroInk,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),

          // Row 3: Dynamic Daily Average Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _heroPillBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _heroPillBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(AppIcons.trendUp, size: 14, color: _heroTrendTeal),
                const SizedBox(width: 6),
                CountUpCurrencyText(
                  amount: dynamicDailyAvg,
                  isMasked: isPrivacyMasked,
                  prefix: 'Daily Average: ',
                  style: GoogleFonts.outfit(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: _heroInk90,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Row 4: Quick Action Pills
          Row(
            children: [
              Expanded(
                child: _buildActionBtn(
                  icon: AppIcons.add,
                  label: 'Add Spend',
                  onTap: onAddExpense,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildActionBtn(
                  icon: Icons.call_split_rounded,
                  label: 'Split Bill',
                  onTap: onSplitBill,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildActionBtn(
                  icon: AppIcons.analytics,
                  label: 'Insights',
                  onTap: onAnalytics,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48, // U2
        decoration: BoxDecoration(
          color: _heroBtnBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _heroBtnBorder),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: _heroInk),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _heroInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
