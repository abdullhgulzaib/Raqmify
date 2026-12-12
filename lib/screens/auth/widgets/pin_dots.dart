import 'package:flutter/material.dart';
import '../../../core/theme/app_palette.dart';

/// Reusable PIN entry indicator wrapped in a high-contrast capsule so the dots
/// remain clearly visible over brand wave backdrops in both Light and Dark modes.
class PinDots extends StatefulWidget {
  final int length;
  final int filled;
  final bool hasError;

  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    this.hasError = false,
  });

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  late final AnimationController _popController;
  late final Animation<double> _popScale;
  int? _poppingIndex;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.15)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.15, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(_popController);
  }

  @override
  void didUpdateWidget(covariant PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filled > oldWidget.filled && widget.filled <= widget.length) {
      final disableAnimations =
          MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (!disableAnimations) {
        _poppingIndex = widget.filled - 1;
        _popController.forward(from: 0);
      }
    } else if (widget.filled < oldWidget.filled) {
      _poppingIndex = null;
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final clampedFilled = widget.filled.clamp(0, widget.length);

    return Semantics(
      label: widget.hasError
          ? 'Incorrect PIN'
          : '$clampedFilled of ${widget.length} PIN digits entered',
      child: Container(
        key: const Key('pin_dots_capsule'),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: palette.border, width: 1),
          boxShadow: [
            BoxShadow(
              color: palette.scrim.withValues(alpha: 0.12),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.length, (index) {
            final isFilled = index < clampedFilled;
            final fillColor = widget.hasError
                ? palette.error
                : isFilled
                    ? palette.primary
                    : Colors.transparent;
            final borderColor = widget.hasError
                ? palette.error
                : isFilled
                    ? palette.primary
                    : palette.secondary;

            final dot = AnimatedContainer(
              key: Key('pin_dot_$index'),
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.symmetric(horizontal: 10),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fillColor,
                border: Border.all(color: borderColor, width: 2),
              ),
            );

            if (_poppingIndex == index) {
              return ScaleTransition(scale: _popScale, child: dot);
            }
            return dot;
          }),
        ),
      ),
    );
  }
}
