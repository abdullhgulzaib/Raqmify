import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/logic/money.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/money_input_formatter.dart';

/// Shows the theme bottom sheet allowing the debtor to pay either the full net
/// balance or a partial amount. Returns the chosen amount in rupees, or null
/// if dismissed.
Future<double?> showSettleAmountSheet(
  BuildContext context, {
  required String creditorName,
  required double netBalance,
}) {
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SettleAmountSheet(
      creditorName: creditorName,
      netBalance: netBalance,
    ),
  );
}

enum SettleMode { full, partial }

class SettleAmountSheet extends StatefulWidget {
  final String creditorName;
  final double netBalance;
  final ValueChanged<double>? onContinue;

  const SettleAmountSheet({
    super.key,
    required this.creditorName,
    required this.netBalance,
    this.onContinue,
  });

  @override
  State<SettleAmountSheet> createState() => _SettleAmountSheetState();
}

class _SettleAmountSheetState extends State<SettleAmountSheet> {
  SettleMode _mode = SettleMode.full;
  final TextEditingController _amountController = TextEditingController();
  String? _errorText;

  Money get _netMoney => Money.fromRupees(widget.netBalance);

  Money get _selectedMoney {
    if (_mode == SettleMode.full) {
      return _netMoney;
    }
    return Money.parse(_amountController.text);
  }

  Money get _remainingMoney {
    final diffPaisa = _netMoney.paisa - _selectedMoney.paisa;
    return Money.fromPaisa(diffPaisa > 0 ? diffPaisa : 0);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _selectQuickPercentage(int percent) {
    final targetPaisa = (_netMoney.paisa * percent) ~/ 100;
    final money = Money.fromPaisa(targetPaisa);
    final formatted = money.format(showPrefix: false);
    setState(() {
      _amountController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
      _errorText = _validatePartial(money);
    });
  }

  String? _validatePartial(Money amount) {
    if (amount.paisa < 100) {
      return 'Enter at least Rs 1.';
    }
    if (amount.paisa > _netMoney.paisa) {
      return 'Amount cannot exceed ${_netMoney.format()}.';
    }
    return null;
  }

  void _handleContinue() {
    if (_mode == SettleMode.full) {
      final result = _netMoney.inRupees;
      if (widget.onContinue != null) {
        widget.onContinue!(result);
      } else {
        Navigator.of(context).pop(result);
      }
      return;
    }

    final parsed = Money.parse(_amountController.text);
    final validationError = _validatePartial(parsed);
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }

    final result = parsed.inRupees;
    if (widget.onContinue != null) {
      widget.onContinue!(result);
    } else {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: palette.elevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: palette.border),
          left: BorderSide(color: palette.border),
          right: BorderSide(color: palette.border),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset + safeBottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Settle Balance',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.secondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'You owe ${widget.creditorName} ${_netMoney.format()}',
                        style: GoogleFonts.outfit(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: palette.secondary),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Two-option segmented control
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: palette.inputFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SegmentOption(
                      label: 'Pay full (${_netMoney.format()})',
                      selected: _mode == SettleMode.full,
                      onTap: () {
                        setState(() {
                          _mode = SettleMode.full;
                          _errorText = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _SegmentOption(
                      label: 'Pay part',
                      selected: _mode == SettleMode.partial,
                      onTap: () {
                        setState(() {
                          _mode = SettleMode.partial;
                          _errorText = null;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),

            if (_mode == SettleMode.partial) ...[
              const SizedBox(height: 16),
              TextField(
                key: const Key('partial_amount_field'),
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [MoneyInputFormatter()],
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: palette.text,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount to pay',
                  prefixText: 'Rs ',
                  prefixStyle: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: palette.secondary,
                  ),
                  hintText: '0',
                  errorText: _errorText,
                ),
                onChanged: (value) {
                  final parsed = Money.parse(value);
                  setState(() {
                    _errorText = value.trim().isEmpty ? null : _validatePartial(parsed);
                  });
                },
              ),
              const SizedBox(height: 12),

              // Quick percentage chips
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [25, 50, 75].map((pct) {
                  return ActionChip(
                    key: Key('quick_pct_$pct'),
                    label: Text(
                      '$pct%',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.primary,
                      ),
                    ),
                    backgroundColor: palette.tealSoft,
                    side: BorderSide(color: palette.primary.withValues(alpha: 0.28)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onPressed: () => _selectQuickPercentage(pct),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 16),

            // Live remaining balance line
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.goldSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.goldBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Remaining after this payment: ${_remainingMoney.format()}',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.goldText,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                key: const Key('settle_continue_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.primary,
                  foregroundColor: palette.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _handleContinue,
                child: Text(
                  'Continue',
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
    );
  }
}

class _SegmentOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? palette.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? palette.onPrimary : palette.text,
            ),
          ),
        ),
      ),
    );
  }
}
