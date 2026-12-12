import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_palette.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/app_empty_state.dart';
import '../../core/widgets/raqmify_motion.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../auth/widgets/security_verification_modal.dart';

class AnalyticsTab extends StatefulWidget {
  const AnalyticsTab({super.key});

  @override
  State<AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends State<AnalyticsTab> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final expenseProvider = Provider.of<ExpenseProvider>(context);
    final analyticsProvider = Provider.of<AnalyticsProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isMasked = authProvider.isPrivacyMasked;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final breakdown = analyticsProvider.getCategoryBreakdown(
      expenseProvider.expenses,
      dark: isDark,
    );
    final totalSpend = expenseProvider.currentMonthTotal;

    final palette = AppPalette.of(context);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text(
          'Expense Analytics',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
        actions: [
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
      body: breakdown.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: AppEmptyState(
                  icon: Icons.pie_chart_outline_rounded,
                  title: 'No expense data to analyze',
                  message: 'Add expenses to see interactive breakdowns and visual charts.',
                ),
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.only(left: 20, right: 20, top: 12, bottom: kContentBottomInset + MediaQuery.of(context).padding.bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Clean Minimal Donut Chart Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Spending Distribution',
                          style: GoogleFonts.outfit(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: palette.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Category breakdown for the current period',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: palette.secondary,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Donut Chart
                        SizedBox(
                          height: 210,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              PieChart(
                                PieChartData(
                                  pieTouchData: PieTouchData(
                                    touchCallback: (event, pieTouchResponse) {
                                      setState(() {
                                        if (!event.isInterestedForInteractions ||
                                            pieTouchResponse == null ||
                                            pieTouchResponse.touchedSection == null) {
                                          _touchedIndex = -1;
                                          return;
                                        }
                                        _touchedIndex = pieTouchResponse
                                            .touchedSection!.touchedSectionIndex;
                                      });
                                    },
                                  ),
                                  borderData: FlBorderData(show: false),
                                  sectionsSpace: 2.5,
                                  centerSpaceRadius: 64,
                                  sections: List.generate(breakdown.length, (i) {
                                    final isTouched = i == _touchedIndex;
                                    final cat = breakdown[i];

                                    return PieChartSectionData(
                                      color: cat.color,
                                      value: cat.totalAmount,
                                      showTitle: false,
                                      radius: isTouched ? 28.0 : 24.0,
                                    );
                                  }),
                                ),
                              ),

                              // Center Total Text
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'TOTAL SPEND',
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: palette.secondary,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    CurrencyFormatter.format(totalSpend, isMasked: isMasked),
                                    style: GoogleFonts.outfit(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: palette.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. High Spend Insight Card
                  if (breakdown.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: palette.tealSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.insights_rounded,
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
                                  'Primary Expense Driver',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${breakdown.first.category} represents ${breakdown.first.percentage.toStringAsFixed(1)}% (${CurrencyFormatter.format(breakdown.first.totalAmount, isMasked: isMasked)}) of your total spending.',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: palette.secondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 20),

                  // 3. Category Breakdown & Legend
                  Text(
                    'Category Breakdown',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: palette.text,
                    ),
                  ),
                  const SizedBox(height: 12),

                  ListView.separated(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: breakdown.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final cat = breakdown[index];
                      final isTouched = index == _touchedIndex;

                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isTouched
                                ? cat.color
                                : palette.border,
                            width: isTouched ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: cat.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    cat.category,
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: palette.text,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${cat.percentage.toStringAsFixed(1)}%',
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: palette.secondary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  CurrencyFormatter.format(cat.totalAmount, isMasked: isMasked),
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: palette.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: cat.percentage / 100,
                                backgroundColor: palette.border,
                                color: cat.color,
                                minHeight: 5,
                              ),
                            ),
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
}
