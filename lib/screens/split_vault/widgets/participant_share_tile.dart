import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/money_input_formatter.dart';

class ParticipantSplitItem {
  final String userId;
  final String name;
  final String email;
  final bool isCurrentUser;
  bool selected;
  double amount;
  double percentage;
  TextEditingController amountController;
  TextEditingController pctController;

  ParticipantSplitItem({
    required this.userId,
    required this.name,
    this.email = '',
    required this.isCurrentUser,
    this.selected = true,
    this.amount = 0.0,
    this.percentage = 0.0,
  })  : amountController = TextEditingController(text: amount > 0 ? amount.toStringAsFixed(0) : ''),
        pctController = TextEditingController(text: percentage > 0 ? percentage.toStringAsFixed(1) : '');

  void dispose() {
    amountController.dispose();
    pctController.dispose();
  }
}

class ParticipantShareTile extends StatelessWidget {
  final ParticipantSplitItem participant;
  final String splitType;
  final double totalAmount;
  final VoidCallback onToggle;
  final ValueChanged<String>? onAmountChanged;
  final ValueChanged<String>? onPercentageChanged;

  const ParticipantShareTile({
    super.key,
    required this.participant,
    required this.splitType,
    required this.totalAmount,
    required this.onToggle,
    this.onAmountChanged,
    this.onPercentageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: participant.selected ? palette.card : palette.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: participant.selected
              ? palette.primary.withValues(alpha: 0.45)
              : palette.border,
        ),
      ),
      child: Row(
        children: [
          // Checkbox with minimum 48dp touch target
          SizedBox(
            width: 48,
            height: 48,
            child: Checkbox(
              value: participant.selected,
              onChanged: (_) => onToggle(),
            ),
          ),

          // Initial Circle Avatar (Avatar recipe for all participants)
          CircleAvatar(
            radius: 16,
            backgroundColor: palette.tealSoft,
            child: Text(
              participant.name.isNotEmpty ? participant.name[0].toUpperCase() : '?',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.primary,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Name and Payer badge
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant.name,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: participant.isCurrentUser ? FontWeight.w700 : FontWeight.w600,
                    color: participant.selected ? palette.text : palette.secondary,
                  ),
                ),
                if (participant.isCurrentUser) ...[
                  Text(
                    'Payer (You paid)',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: palette.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (splitType == 'Custom') ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: palette.goldSoft,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.goldBorder),
                      ),
                      child: Text(
                        'Auto-calculated',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.goldText,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          // Share input or display
          if (splitType == 'Equal')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: participant.selected ? palette.inputFill : palette.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.border),
              ),
              child: Text(
                participant.selected ? 'Rs ${participant.amount.toStringAsFixed(0)}' : 'Excluded',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: participant.selected ? palette.text : palette.secondary,
                ),
              ),
            )
          else if (splitType == 'Custom')
            SizedBox(
              width: 110,
              child: TextField(
                controller: participant.amountController,
                enabled: participant.selected,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  MoneyInputFormatter(),
                ],
                textAlign: TextAlign.right,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
                decoration: InputDecoration(
                  prefixText: 'Rs ',
                  prefixStyle: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  fillColor: participant.selected ? palette.inputFill : palette.background,
                ),
                onChanged: onAmountChanged,
              ),
            )
          else if (splitType == 'Percentage')
            SizedBox(
              width: 80,
              child: TextField(
                controller: participant.pctController,
                enabled: participant.selected,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.right,
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
                decoration: InputDecoration(
                  suffixText: '%',
                  suffixStyle: GoogleFonts.outfit(fontSize: 12, color: palette.secondary),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  fillColor: participant.selected ? palette.inputFill : palette.background,
                ),
                onChanged: onPercentageChanged,
              ),
            ),
        ],
      ),
    );
  }
}
