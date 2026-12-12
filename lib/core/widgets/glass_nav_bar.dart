// lib/core/widgets/glass_nav_bar.dart
// Floating, blurred "glass" bottom navigation (iOS style) with two looks:
//   GlassNavStyle.emerald  dark emerald glass, works in light and dark mode (recommended)
//   GlassNavStyle.neutral  white / near-black frosted glass
// Needs Scaffold(extendBody: true) so content scrolls underneath the bar.
import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Add this much bottom padding to scrollables so the last item is never hidden.
const double kGlassNavInset = 100;

const Color _emeraldGlassTint = Color(0xE00B3D34); // brand-surface
const Color _emeraldGlassSolid = Color(0xFF0B3D34); // brand-surface
const Color _emeraldGlassBorder = Color(0x4016C79A); // brand-surface
const Color _emeraldGlassActive = Color(0xFF5EE6BE); // brand-surface
const Color _emeraldGlassInactive = Color(0xFFC9D8D2); // brand-surface

const Color _neutralDarkTint = Color(0xB3101817); // brand-surface
const Color _neutralLightTint = Color(0xB3FFFFFF); // brand-surface
const Color _neutralDarkSolid = Color(0xFF15221E); // brand-surface
const Color _neutralLightSolid = Colors.white; // brand-surface
const Color _neutralDarkBorder = Color(0x33FFFFFF); // brand-surface
const Color _neutralLightBorder = Color(0x99FFFFFF); // brand-surface
const Color _neutralDarkActive = Color(0xFF16C79A); // brand-surface
const Color _neutralLightActive = Color(0xFF0B3D34); // brand-surface
const Color _neutralDarkInactive = Color(0xFFA6B5AE); // brand-surface
const Color _neutralLightInactive = Color(0xFF61716D); // brand-surface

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

class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.style = GlassNavStyle.emerald,
    this.blur = 22,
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
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final emerald = style == GlassNavStyle.emerald;

    // Colours were checked for WCAG contrast over the worst-case backgrounds
    // (white and bright teal content scrolling underneath).
    final Color tint;
    final Color solid;
    final Color border;
    final Color active;
    final Color inactive;
    if (emerald) {
      tint = _emeraldGlassTint;
      solid = _emeraldGlassSolid;
      border = _emeraldGlassBorder;
      active = _emeraldGlassActive;
      inactive = _emeraldGlassInactive;
    } else {
      tint = dark ? _neutralDarkTint : _neutralLightTint;
      solid = dark ? _neutralDarkSolid : _neutralLightSolid;
      border = dark ? _neutralDarkBorder : _neutralLightBorder;
      active = dark ? _neutralDarkActive : _neutralLightActive;
      inactive = dark ? _neutralDarkInactive : _neutralLightInactive;
    }

    final bar = Container(
      height: 68,
      decoration: BoxDecoration(
        color: reduceTransparency ? solid : tint,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: border, width: 1),
      ),
      // Transparent Material so InkWell ripples draw above the glass colour.
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavButton(
                  item: items[i],
                  selected: i == currentIndex,
                  active: active,
                  inactive: inactive,
                  onTap: () {
                    if (i != currentIndex) unawaited(HapticFeedback.selectionClick());
                    onTap(i);
                  },
                ),
              ),
          ],
        ),
      ),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                  color: _glassShadowColor.withAlpha(dark || emerald ? 70 : 18),
                  blurRadius: 24,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: reduceTransparency
                ? bar
                : BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: bar),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.active,
    required this.inactive,
    required this.onTap,
  });

  final GlassNavItem item;
  final bool selected;
  final Color active, inactive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? active : inactive;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        preferBelow: false,
        verticalOffset: 30,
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
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 12, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? active.withAlpha(38) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: 26,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
