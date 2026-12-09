// lib/core/theme/app_palette.dart
// Light and dark colour tokens. Use AppPalette.of(context).<token> instead of hardcoded Color(0x...).
// Contrast (WCAG) was calculated for the text and accent pairs noted below.
import 'package:flutter/material.dart';

const double kContentBottomInset = 100.0;

class AppPalette {
  const AppPalette._({
    required this.background,
    required this.card,
    required this.elevated,
    required this.primary,
    required this.onPrimary,
    required this.text,
    required this.secondary,
    required this.gold,
    required this.goldText,
    required this.border,
    required this.borderStrong,
    required this.inputFill,
    required this.error,
    required this.success,
    required this.warning,
  });

  final Color background, card, elevated; // screen, cards, sheets and dialogs
  final Color primary, onPrimary; // buttons, active states, text on them
  final Color text, secondary;
  final Color gold; // fills, icons, chart accents
  final Color goldText; // gold when used as TEXT (the plain gold fails contrast on light)
  final Color border, borderStrong; // card/divider border, input outline
  final Color inputFill;
  final Color error, success, warning;

  static const light = AppPalette._(
    background: Color(0xFFF7F8F6),
    card: Color(0xFFFFFFFF),
    elevated: Color(0xFFFFFFFF),
    primary: Color(0xFF0B3D34),
    onPrimary: Color(0xFFFFFFFF),
    text: Color(0xFF101817),
    secondary: Color(0xFF61716D),
    gold: Color(0xFFD4AF6B),
    goldText: Color(0xFF8A6A1F),
    border: Color(0xFFE2EAE5),
    borderStrong: Color(0xFFC9D5CE),
    inputFill: Color(0xFFF1F4F2),
    error: Color(0xFFD92D20),
    success: Color(0xFF0B3D34),
    warning: Color(0xFF8A6A1F),
  );

  static const dark = AppPalette._(
    background: Color(0xFF171F1D),
    card: Color(0xFF202B27),
    elevated: Color(0xFF27352F),
    primary: Color(0xFF16C79A),
    onPrimary: Color(0xFF101817), // dark text on the teal button (white on teal fails contrast)
    text: Color(0xFFE8EFEB),
    secondary: Color(0xFFA6B5AE),
    gold: Color(0xFFD4AF6B),
    goldText: Color(0xFFD4AF6B),
    border: Color(0xFF35443D),
    borderStrong: Color(0xFF4A5A53),
    inputFill: Color(0xFF1B2622),
    error: Color(0xFFFF6B6B),
    success: Color(0xFF16C79A),
    warning: Color(0xFFD4AF6B),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
