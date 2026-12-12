// lib/core/widgets/glass_nav_bar.dart
// Floating, blurred Emerald "Notch Dock" bottom navigation bar with an animated
// concave cutout and elevated glowing active orb.
//   GlassNavStyle.emerald  deep emerald glass dock in both light and dark mode (recommended)
//   GlassNavStyle.neutral  white / charcoal adaptive frosted dock
// Needs Scaffold(extendBody: true) so content scrolls underneath the bar.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Add this much bottom padding to scrollables so the last item is never hidden.
const double kGlassNavInset = 100;

const double _kDockHeight = 64.0;
const double _kOrbSize = 48.0;
const double _kOrbOverhang = 18.0;
const double _kTotalHeight = _kDockHeight + _kOrbOverhang; // 82 dp
const double _kInnerHorizontalPad = 14.0;
const double _kBottomCornerRadius = 26.0;
const double _kTopCornerRadius = 22.0;
const double _kNotchHalfWidth = 33.0;
const double _kNotchDepth = 26.0;

// Brand-surface palette tokens for the Notch Dock (enforced by no_hardcoded_colors_test.dart)
const Color _emeraldLightGlassFill = Color(0xEB0B3D34); // brand-surface
const Color _emeraldLightSolidFill = Color(0xFF0B3D34); // brand-surface
const Color _emeraldLightBorder = Color(0x4D5EE6BE); // brand-surface
const Color _emeraldLightInactive = Color(0xFFC9D8D2); // brand-surface
const Color _emeraldLightOrbStart = Color(0xFF1AD1A1); // brand-surface
const Color _emeraldLightOrbEnd = Color(0xFF0E6B59); // brand-surface
const Color _emeraldLightOrbIcon = Colors.white; // brand-surface

const Color _emeraldDarkGlassFill = Color(0xE00B2F28); // brand-surface
const Color _emeraldDarkSolidFill = Color(0xFF0B2F28); // brand-surface
const Color _emeraldDarkBorder = Color(0x4D16C79A); // brand-surface
const Color _emeraldDarkInactive = Color(0xFFA9C2B9); // brand-surface
const Color _emeraldDarkOrbStart = Color(0xFF27E3B2); // brand-surface
const Color _emeraldDarkOrbEnd = Color(0xFF12A37E); // brand-surface
const Color _emeraldDarkOrbIcon = Color(0xFF081C17); // brand-surface
const Color _emeraldOrbGlow = Color(0xFF16C79A); // brand-surface

const Color _neutralLightGlassFill = Color(0xEBFFFFFF); // brand-surface
const Color _neutralLightSolidFill = Colors.white; // brand-surface
const Color _neutralLightBorder = Color(0xFFD3E0D9); // brand-surface
const Color _neutralLightInactive = Color(0xFF61716D); // brand-surface
const Color _neutralLightOrbStart = Color(0xFF125E50); // brand-surface
const Color _neutralLightOrbEnd = Color(0xFF0B3D34); // brand-surface
const Color _neutralLightOrbIcon = Colors.white; // brand-surface
const Color _neutralLightOrbGlow = Color(0xFF0B3D34); // brand-surface

const Color _neutralDarkGlassFill = Color(0xE6202B27); // brand-surface
const Color _neutralDarkSolidFill = Color(0xFF202B27); // brand-surface
const Color _neutralDarkBorder = Color(0x4716C79A); // brand-surface
const Color _neutralDarkInactive = Color(0xFFA6B5AE); // brand-surface

const Color _orbSpecularTop = Color(0x47FFFFFF); // brand-surface
const Color _orbSpecularBottom = Color(0x00FFFFFF); // brand-surface
const Color _glassShadowColor = Colors.black; // brand-surface
const Color _tooltipBg = Color(0xFF0B3D34); // brand-surface
const Color _tooltipBorder = Color(0x5516C79A); // brand-surface
const Color _tooltipTextColor = Colors.white; // brand-surface

enum GlassNavStyle { emerald, neutral }

class GlassNavItem {
  const GlassNavItem({required this.icon, required this.label, IconData? selectedIcon})
      : selectedIcon = selectedIcon ?? icon;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

class GlassNavBar extends StatefulWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.style = GlassNavStyle.emerald,
    this.blur = 20,
    this.reduceTransparency = false,
  });

  final List<GlassNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final GlassNavStyle style;
  final double blur;

  /// Solid fallback for low-end phones or a user setting ("Reduce transparency").
  final bool reduceTransparency;

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _fromIndex;
  late double _toIndex;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.currentIndex.toDouble();
    _toIndex = widget.currentIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant GlassNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      final currentAnimated = _currentAnimatedIndex();
      _fromIndex = currentAnimated;
      _toIndex = widget.currentIndex.toDouble();

      final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (disableAnimations) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  double _currentAnimatedIndex() {
    final t = Curves.easeOutBack.transform(_controller.value);
    return _fromIndex + (_toIndex - _fromIndex) * t;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final emerald = widget.style == GlassNavStyle.emerald;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final Color dockFill;
    final Color dockBorder;
    final Color inactiveColor;
    final Color orbStart;
    final Color orbEnd;
    final Color orbIconColor;
    final Color orbGlowColor;

    if (emerald) {
      if (dark) {
        dockFill = widget.reduceTransparency ? _emeraldDarkSolidFill : _emeraldDarkGlassFill;
        dockBorder = _emeraldDarkBorder;
        inactiveColor = _emeraldDarkInactive;
        orbStart = _emeraldDarkOrbStart;
        orbEnd = _emeraldDarkOrbEnd;
        orbIconColor = _emeraldDarkOrbIcon;
        orbGlowColor = _emeraldOrbGlow;
      } else {
        dockFill = widget.reduceTransparency ? _emeraldLightSolidFill : _emeraldLightGlassFill;
        dockBorder = _emeraldLightBorder;
        inactiveColor = _emeraldLightInactive;
        orbStart = _emeraldLightOrbStart;
        orbEnd = _emeraldLightOrbEnd;
        orbIconColor = _emeraldLightOrbIcon;
        orbGlowColor = _emeraldOrbGlow;
      }
    } else {
      if (dark) {
        dockFill = widget.reduceTransparency ? _neutralDarkSolidFill : _neutralDarkGlassFill;
        dockBorder = _neutralDarkBorder;
        inactiveColor = _neutralDarkInactive;
        orbStart = _emeraldDarkOrbStart;
        orbEnd = _emeraldDarkOrbEnd;
        orbIconColor = _emeraldDarkOrbIcon;
        orbGlowColor = _emeraldOrbGlow;
      } else {
        dockFill = widget.reduceTransparency ? _neutralLightSolidFill : _neutralLightGlassFill;
        dockBorder = _neutralLightBorder;
        inactiveColor = _neutralLightInactive;
        orbStart = _neutralLightOrbStart;
        orbEnd = _neutralLightOrbEnd;
        orbIconColor = _neutralLightOrbIcon;
        orbGlowColor = _neutralLightOrbGlow;
      }
    }

    final count = widget.items.isEmpty ? 1 : widget.items.length;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: SizedBox(
          height: _kTotalHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final usableWidth = math.max(1.0, width - (_kInnerHorizontalPad * 2));
              final slotWidth = usableWidth / count;

              return AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final animIdx = disableAnimations
                      ? widget.currentIndex.toDouble()
                      : _currentAnimatedIndex();
                  final clampedIdx = animIdx.clamp(-0.15, (count - 1) + 0.15);
                  final notchCenterX =
                      _kInnerHorizontalPad + (clampedIdx + 0.5) * slotWidth;
                  final orbLeft = notchCenterX - (_kOrbSize / 2);

                  final notchClipper = _NotchDockClipper(centerX: notchCenterX);

                  final dockBody = Container(
                    width: width,
                    height: _kDockHeight,
                    color: dockFill,
                  );

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Soft drop shadow + notched frosted/solid dock bar + hairline border
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: _kDockHeight,
                        child: CustomPaint(
                          painter: _NotchDockShadowPainter(
                            centerX: notchCenterX,
                            shadowColor: _glassShadowColor.withAlpha(dark || emerald ? 80 : 28),
                          ),
                          child: ClipPath(
                            clipper: notchClipper,
                            child: widget.reduceTransparency
                                ? dockBody
                                : BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: widget.blur,
                                      sigmaY: widget.blur,
                                    ),
                                    child: dockBody,
                                  ),
                          ),
                        ),
                      ),

                      // Crisp hairline contour stroke around the curved notch & pill
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: _kDockHeight,
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _NotchDockBorderPainter(
                              centerX: notchCenterX,
                              borderColor: dockBorder,
                            ),
                          ),
                        ),
                      ),

                      // 2. Elevated glowing active orb backdrop (slides into notch)
                      Positioned(
                        left: orbLeft,
                        top: 2,
                        width: _kOrbSize,
                        height: _kOrbSize,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [orbStart, orbEnd],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: orbGlowColor.withAlpha(
                                    widget.reduceTransparency ? 58 : 115,
                                  ),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 6),
                                ),
                                BoxShadow(
                                  color: _glassShadowColor.withAlpha(dark ? 95 : 42),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(1.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.center,
                                    colors: [_orbSpecularTop, _orbSpecularBottom],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 3. Interactive tab slots (full height so active orb icon is hit-testable & tooltipped)
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _kInnerHorizontalPad,
                          ),
                          child: child!,
                        ),
                      ),
                    ],
                  );
                },
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.items.length; i++)
                        Expanded(
                          child: _NotchNavSlot(
                            item: widget.items[i],
                            selected: i == widget.currentIndex,
                            orbIconColor: orbIconColor,
                            inactiveColor: inactiveColor,
                            disableAnimations: disableAnimations,
                            onTap: () {
                              if (i != widget.currentIndex) {
                                unawaited(HapticFeedback.selectionClick());
                              }
                              widget.onTap(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NotchNavSlot extends StatelessWidget {
  const _NotchNavSlot({
    required this.item,
    required this.selected,
    required this.orbIconColor,
    required this.inactiveColor,
    required this.disableAnimations,
    required this.onTap,
  });

  final GlassNavItem item;
  final bool selected;
  final Color orbIconColor;
  final Color inactiveColor;
  final bool disableAnimations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        preferBelow: false,
        verticalOffset: selected ? 34 : 30,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _tooltipBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _tooltipBorder),
          boxShadow: [
            BoxShadow(
              color: _glassShadowColor.withAlpha(60),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        textStyle: const TextStyle(
          color: _tooltipTextColor,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: SizedBox(
            height: _kTotalHeight,
            child: AnimatedPadding(
              duration: duration,
              curve: Curves.easeOutBack,
              // Selected icon sits centered inside the 48 dp floating orb (top: 2..50 -> center 26);
              // Inactive icon sits centered vertically inside the 64 dp lower dock (top: 18..82 -> center 50).
              padding: EdgeInsets.only(
                top: selected ? 2.0 : _kOrbOverhang,
                bottom: selected ? (_kTotalHeight - _kOrbSize - 2.0) : 0.0,
              ),
              child: Center(
                child: AnimatedScale(
                  duration: duration,
                  curve: Curves.easeOutBack,
                  scale: selected ? 1.06 : 1.0,
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 24,
                    color: selected ? orbIconColor : inactiveColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared curved-notch pill path builder for clipper, border, and shadow painters.
Path _buildNotchDockPath(Size size, double centerX) {
  final w = size.width;
  final h = size.height;
  final bottomR = math.min(_kBottomCornerRadius, h / 2);

  final safeCx = centerX.clamp(24.0, math.max(24.0, w - 24.0)).toDouble();
  final rawLeft = safeCx - _kNotchHalfWidth;
  final rawRight = safeCx + _kNotchHalfWidth;

  final topLeftR = math.min(_kTopCornerRadius, math.max(10.0, rawLeft));
  final topRightR = math.min(_kTopCornerRadius, math.max(10.0, w - rawRight));

  final leftStart = math.max(topLeftR, rawLeft);
  final rightEnd = math.min(w - topRightR, rawRight);

  final leftSpan = math.max(12.0, safeCx - leftStart);
  final rightSpan = math.max(12.0, rightEnd - safeCx);

  final path = Path()
    ..moveTo(topLeftR, 0)
    ..lineTo(leftStart, 0)
    // Smooth concave dip into notch center
    ..cubicTo(
      leftStart + leftSpan * 0.42,
      0,
      safeCx - leftSpan * 0.62,
      _kNotchDepth,
      safeCx,
      _kNotchDepth,
    )
    // Smooth concave rise out of notch center
    ..cubicTo(
      safeCx + rightSpan * 0.62,
      _kNotchDepth,
      rightEnd - rightSpan * 0.42,
      0,
      rightEnd,
      0,
    )
    ..lineTo(w - topRightR, 0)
    ..quadraticBezierTo(w, 0, w, topRightR)
    ..lineTo(w, h - bottomR)
    ..quadraticBezierTo(w, h, w - bottomR, h)
    ..lineTo(bottomR, h)
    ..quadraticBezierTo(0, h, 0, h - bottomR)
    ..lineTo(0, topLeftR)
    ..quadraticBezierTo(0, 0, topLeftR, 0)
    ..close();

  return path;
}

class _NotchDockClipper extends CustomClipper<Path> {
  const _NotchDockClipper({required this.centerX});

  final double centerX;

  @override
  Path getClip(Size size) => _buildNotchDockPath(size, centerX);

  @override
  bool shouldReclip(covariant _NotchDockClipper oldClipper) =>
      (oldClipper.centerX - centerX).abs() > 0.01;
}

class _NotchDockShadowPainter extends CustomPainter {
  const _NotchDockShadowPainter({
    required this.centerX,
    required this.shadowColor,
  });

  final double centerX;
  final Color shadowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildNotchDockPath(size, centerX);
    final paint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.save();
    canvas.translate(0, 7);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NotchDockShadowPainter oldDelegate) =>
      (oldDelegate.centerX - centerX).abs() > 0.01 ||
      oldDelegate.shadowColor != shadowColor;
}

class _NotchDockBorderPainter extends CustomPainter {
  const _NotchDockBorderPainter({
    required this.centerX,
    required this.borderColor,
  });

  final double centerX;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildNotchDockPath(size, centerX);
    final paint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _NotchDockBorderPainter oldDelegate) =>
      (oldDelegate.centerX - centerX).abs() > 0.01 ||
      oldDelegate.borderColor != borderColor;
}
