import 'package:flutter/material.dart';
import '../../../core/utils/currency_formatter.dart';

/// An animated currency text widget that animates numeric value changes
/// from a previous amount to a new target amount over a specified duration
/// using [TweenAnimationBuilder].
///
/// Automatically skips animation when [MediaQuery.disableAnimationsOf] is true
/// or when [isMasked] is true.
class CountUpCurrencyText extends StatefulWidget {
  final double amount;
  final bool isMasked;
  final String prefix;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;
  final bool showDecimals;

  const CountUpCurrencyText({
    super.key,
    required this.amount,
    this.isMasked = false,
    this.prefix = '',
    this.style,
    this.duration = const Duration(milliseconds: 600),
    this.curve = Curves.easeOutCubic,
    this.showDecimals = false,
  });

  @override
  State<CountUpCurrencyText> createState() => _CountUpCurrencyTextState();
}

class _CountUpCurrencyTextState extends State<CountUpCurrencyText> {
  late double _previousAmount;

  @override
  void initState() {
    super.initState();
    _previousAmount = 0.0;
  }

  @override
  void didUpdateWidget(CountUpCurrencyText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amount != widget.amount) {
      _previousAmount = oldWidget.amount;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // Skip animation when animations are disabled at system level or when privacy mask is on
    if (disableAnimations || widget.isMasked) {
      return Text(
        '${widget.prefix}${CurrencyFormatter.format(widget.amount, isMasked: widget.isMasked, showDecimals: widget.showDecimals)}',
        style: widget.style,
      );
    }

    final isTargetWhole = (widget.amount % 1 == 0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: _previousAmount, end: widget.amount),
      duration: widget.duration,
      curve: widget.curve,
      builder: (context, value, child) {
        final formattedValue = isTargetWhole ? value.roundToDouble() : value;
        return Text(
          '${widget.prefix}${CurrencyFormatter.format(formattedValue, isMasked: false, showDecimals: widget.showDecimals)}',
          style: widget.style,
        );
      },
    );
  }
}
