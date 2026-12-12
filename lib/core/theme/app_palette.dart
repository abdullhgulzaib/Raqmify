// lib/core/theme/app_palette.dart
// Light and dark colour tokens. Use AppPalette.of(context).<token> instead of hardcoded Color(0x...).
// Contrast (WCAG) is enforced by test/palette_contrast_test.dart.
import 'package:flutter/material.dart';

const double kContentBottomInset = 100.0;

class AppPalette {
  const AppPalette._({
    required this.background,
    required this.card,
    required this.elevated,
    required this.inputFill,
    required this.primary,
    required this.onPrimary,
    required this.text,
    required this.secondary,
    required this.hint,
    required this.border,
    required this.borderStrong,
    required this.tealSoft,
    required this.gold,
    required this.goldText,
    required this.goldSoft,
    required this.goldBorder,
    required this.onGold,
    required this.error,
    required this.success,
    required this.warning,
    required this.scrim,
  });

  final Color background, card, elevated; // screen, cards, sheets and dialogs
  final Color inputFill; // text fields, inset chips
  final Color primary, onPrimary; // buttons, active states, text on them
  final Color text, secondary, hint;
  final Color border, borderStrong; // card/divider border, input outline
  final Color tealSoft; // icon tiles, avatar circles (primary icon inside)
  final Color gold; // fills, icons, chart accents
  final Color goldText; // gold when used as TEXT (plain gold fails contrast on light)
  final Color goldSoft, goldBorder, onGold; // gold chips, outlines, text on solid gold
  final Color error, success, warning;
  final Color scrim; // backdrop behind dialogs and modals

  static const light = AppPalette._(
    background: Color(0xFFF7F8F6),
    card: Color(0xFFFFFFFF),
    elevated: Color(0xFFFFFFFF),
    inputFill: Color(0xFFF1F4F2),
    primary: Color(0xFF0B3D34),
    onPrimary: Color(0xFFFFFFFF),
    text: Color(0xFF101817),
    secondary: Color(0xFF61716D),
    hint: Color(0xFF61716D),
    border: Color(0xFFE2EAE5),
    borderStrong: Color(0xFFC9D5CE),
    tealSoft: Color(0x140B3D34),
    gold: Color(0xFFD4AF6B),
    goldText: Color(0xFF8A6A1F),
    goldSoft: Color(0x24D4AF6B),
    goldBorder: Color(0x66D4AF6B),
    onGold: Color(0xFF101817),
    error: Color(0xFFD92D20),
    success: Color(0xFF0B3D34),
    warning: Color(0xFF8A6A1F),
    scrim: Color(0x80000000),
  );

  static const dark = AppPalette._(
    background: Color(0xFF171F1D),
    card: Color(0xFF202B27),
    elevated: Color(0xFF27352F),
    inputFill: Color(0xFF1B2622),
    primary: Color(0xFF16C79A),
    onPrimary: Color(0xFF101817), // dark text on the teal button (white on teal fails contrast)
    text: Color(0xFFE8EFEB),
    secondary: Color(0xFFA6B5AE),
    hint: Color(0xCCA6B5AE),
    border: Color(0xFF35443D),
    borderStrong: Color(0xFF4A5A53),
    tealSoft: Color(0x2416C79A),
    gold: Color(0xFFD4AF6B),
    goldText: Color(0xFFD4AF6B),
    goldSoft: Color(0x24D4AF6B),
    goldBorder: Color(0x59D4AF6B),
    onGold: Color(0xFF101817),
    error: Color(0xFFFF6B6B),
    success: Color(0xFF16C79A),
    warning: Color(0xFFD4AF6B),
    scrim: Color(0xB3000000),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
