import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/services/retention_service.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../models/expense_model.dart';

class RetentionAlertBanner extends StatelessWidget {
  final RetentionStatus status;
  final List<ExpenseModel> expenses;
  final String userName;
  final String userEmail;
  final VoidCallback? onDismiss;

  const RetentionAlertBanner({
    super.key,
    required this.status,
    required this.expenses,
    required this.userName,
    required this.userEmail,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    if (!status.isApproachingPrune) return const SizedBox.shrink();

    final palette = AppPalette.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.goldSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: palette.goldBorder,
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.warning, color: palette.gold, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '60-Day Data Pruning Notice',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.goldText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${status.daysRemaining}d left',
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.goldText,
                  ),
                ),
              ),
              if (onDismiss != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  color: palette.goldText,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  tooltip: 'Dismiss alert',
                  onPressed: onDismiss,
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${status.affectedRecordCount} records will be archived soon under the 60-day university lab retention policy.',
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              color: palette.text,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 36,
            child: FilledButton.icon(
              onPressed: () {
                PdfStatementGenerator.printOrShareStatement(
                  userName: userName,
                  userEmail: userEmail,
                  expenses: expenses,
                  periodName: 'Retention Backup (Past 60 Days)',
                );
                onDismiss?.call();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'PDF statement exported. Retention notice dismissed.',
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
              },
              icon: const Icon(AppIcons.download, size: 16),
              label: const Text('Download PDF Statement'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
