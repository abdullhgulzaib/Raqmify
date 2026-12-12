import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_palette.dart';

class SplitTypeSelector extends StatelessWidget {
  final String selectedType;
  final ValueChanged<String> onTypeChanged;

  const SplitTypeSelector({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.inputFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _buildSplitTypeTab(context, 'Equal', 'Equal Split', Icons.balance_rounded, palette),
          _buildSplitTypeTab(context, 'Custom', 'Exact Amount', Icons.tune_rounded, palette),
          _buildSplitTypeTab(context, 'Percentage', 'Percentage %', Icons.percent_rounded, palette),
        ],
      ),
    );
  }

  Widget _buildSplitTypeTab(
    BuildContext context,
    String type,
    String label,
    IconData icon,
    AppPalette palette,
  ) {
    final isSel = selectedType == type;

    return Expanded(
      child: GestureDetector(
        onTap: () => onTypeChanged(type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSel ? palette.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSel ? palette.onPrimary : palette.secondary,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                  color: isSel ? palette.onPrimary : palette.secondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
