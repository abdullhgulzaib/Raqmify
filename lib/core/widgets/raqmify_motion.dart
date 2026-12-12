// lib/core/widgets/raqmify_motion.dart
// "Rise": Raqmify's signature motion, built from the logo's three ascending bars.
//   RaqmifyLoader        looping wave           (loading, pull-to-refresh)
//   RaqmifySuccess       plays once, then onDone (proof verified, settled)
//   RaqmifyPrivacyMark   bool-driven            (privacy vault toggle)
// All three respect the system "remove animations" setting.
import 'dart:math' as math;
import 'package:flutter/material.dart';

const List<double> _kFinal = [0.44, 0.72, 1.0];

const Color _riseTeal = Color(0xFF16C79A); // brand-surface
const Color _riseGold = Color(0xFFD4AF6B); // brand-surface
const Color _riseBadgeCheckInk = Colors.white; // brand-surface

double _lerp(double a, double b, double t) => a + (b - a) * t;
double _seg(double t, double start, double len) =>
    ((t - start) / len).clamp(0.0, 1.0).toDouble();

class _BarsPainter extends CustomPainter {
  const _BarsPainter({
    required this.heights,
    this.dim = 1.0,
    this.ring = 0.0,
    this.badge = 0.0,
  });

  static const Color _color = _riseTeal;
  static const Color _accent = _riseGold;

  final List<double> heights;
  final double dim, ring, badge;

  @override
  void paint(Canvas canvas, Size s) {
    final hasRing = ring > 0 || badge > 0;
    final w = hasRing ? s.width * 0.13 : s.width * 0.18;
    final gap = hasRing ? s.width * 0.065 : s.width * 0.10;
    final left = (s.width - (3 * w + 2 * gap)) / 2;
    final base = hasRing ? s.height * 0.77 : s.height * 0.88;
    final maxH = hasRing ? s.height * 0.52 : s.height * 0.76;
    final colors = [_color, _accent, _color];

    for (var i = 0; i < 3; i++) {
      final h = maxH * heights[i];
      if (h < 1) continue;
      final r = Radius.circular(math.min(w / 2, h));
      final rect = Rect.fromLTWH(left + i * (w + gap), base - h, w, h);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: r,
          topRight: r,
          bottomLeft: Radius.circular(math.min(w * 0.2, 4)),
          bottomRight: Radius.circular(math.min(w * 0.2, 4)),
        ),
        Paint()..color = colors[i].withAlpha((dim.clamp(0.0, 1.0) * 255).round()),
      );
    }

    if (ring > 0) {
      final radius = s.width * 0.44;
      canvas.drawArc(
        Rect.fromCircle(center: s.center(Offset.zero), radius: radius),
        -math.pi / 2,
        2 * math.pi * ring.clamp(0.0, 1.0),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.width * 0.03
          ..strokeCap = StrokeCap.round
          ..color = _color,
      );
    }

    if (badge > 0) {
      final radius = s.width * 0.44;
      // Positioned on the top-left circle circumference (-135 degrees)
      const angle = -3 * math.pi / 4;
      final center = s.center(Offset.zero);
      final c = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      final r = math.max(s.width * 0.13 * badge, 0.0);
      canvas.drawCircle(c, r, Paint()..color = _color);
      final check = Path()
        ..moveTo(c.dx - r * 0.42, c.dy + r * 0.04)
        ..lineTo(c.dx - r * 0.1, c.dy + r * 0.38)
        ..lineTo(c.dx + r * 0.45, c.dy - r * 0.28);
      canvas.drawPath(
        check,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.width * 0.026
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = _riseBadgeCheckInk,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter old) => true;
}

/// Looping wave. Use while data loads.
class RaqmifyLoader extends StatefulWidget {
  const RaqmifyLoader({super.key, this.size = 48});
  final double size;

  @override
  State<RaqmifyLoader> createState() => _RaqmifyLoaderState();
}

class _RaqmifyLoaderState extends State<RaqmifyLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final hs = [
              for (var i = 0; i < 3; i++)
                _kFinal[i] *
                    (0.35 + 0.65 * (0.5 + 0.5 * math.sin(2 * math.pi * (t - i * 0.14))))
            ];
            return CustomPaint(painter: _BarsPainter(heights: hs));
          },
        ),
      ),
    );
  }
}

/// Plays once (about 0.9 s) then calls [onDone]. Use in the "proof verified" dialog.
class RaqmifySuccess extends StatefulWidget {
  const RaqmifySuccess({super.key, this.size = 96, this.onDone});
  final double size;
  final VoidCallback? onDone;

  @override
  State<RaqmifySuccess> createState() => _RaqmifySuccessState();
}

class _RaqmifySuccessState extends State<RaqmifySuccess>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && !_done) {
        _done = true;
        widget.onDone?.call();
      }
    });
    _c.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) _c.value = 1.0;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Completed',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final hs = [
              for (var i = 0; i < 3; i++)
                _kFinal[i] * Curves.easeOutBack.transform(_seg(t, i * 0.1, 0.45))
            ];
            return CustomPaint(
              painter: _BarsPainter(
                heights: hs,
                ring: Curves.easeInOut.transform(_seg(t, 0.4, 0.5)),
                badge: Curves.elasticOut.transform(_seg(t, 0.55, 0.4)),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Bars rise when [revealed] is true and flatten and dim when false.
class RaqmifyPrivacyMark extends StatelessWidget {
  const RaqmifyPrivacyMark({super.key, required this.revealed, this.size = 28});
  final bool revealed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: revealed ? 'Balances visible' : 'Balances hidden',
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: revealed ? 1.0 : 0.0),
        duration: still ? Duration.zero : const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) {
          final hs = [
            for (var i = 0; i < 3; i++)
              _lerp(0.32, _kFinal[i], _seg(v, i * 0.15, 0.7))
          ];
          return SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
                painter: _BarsPainter(heights: hs, dim: _lerp(0.45, 1.0, v))),
          );
        },
      ),
    );
  }
}

// Usage
//   Privacy toggle:  HapticFeedback.selectionClick(); setState(() => _revealed = !_revealed);
//                    RaqmifyPrivacyMark(revealed: _revealed)
//   Verified dialog: RaqmifySuccess(onDone: () => Navigator.of(context).pop())
//   Loading:         const Center(child: RaqmifyLoader())
