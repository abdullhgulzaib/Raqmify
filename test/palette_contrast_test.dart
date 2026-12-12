import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raqmify/core/theme/app_palette.dart';
import 'package:raqmify/providers/analytics_provider.dart';

double _channelLuminance(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _relativeLuminance(Color color) {
  final r = _channelLuminance(color.r);
  final g = _channelLuminance(color.g);
  final b = _channelLuminance(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color foreground, Color background) {
  final effectiveFg = foreground.a < 1.0
      ? Color.alphaBlend(foreground, background)
      : foreground;
  final l1 = _relativeLuminance(effectiveFg);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  void checkPaletteContrast(String name, AppPalette p) {
    test('$name meets WCAG contrast thresholds', () {
      expect(_contrastRatio(p.text, p.background), greaterThanOrEqualTo(4.5),
          reason: '$name text on background');
      expect(_contrastRatio(p.text, p.card), greaterThanOrEqualTo(4.5),
          reason: '$name text on card');
      expect(_contrastRatio(p.text, p.elevated), greaterThanOrEqualTo(4.5),
          reason: '$name text on elevated');
      expect(_contrastRatio(p.text, p.inputFill), greaterThanOrEqualTo(4.5),
          reason: '$name text on inputFill');

      expect(_contrastRatio(p.secondary, p.background), greaterThanOrEqualTo(4.5),
          reason: '$name secondary on background');
      expect(_contrastRatio(p.secondary, p.card), greaterThanOrEqualTo(4.5),
          reason: '$name secondary on card');
      expect(_contrastRatio(p.secondary, p.elevated), greaterThanOrEqualTo(4.5),
          reason: '$name secondary on elevated');

      expect(_contrastRatio(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5),
          reason: '$name onPrimary on primary');

      final tealOverCard = Color.alphaBlend(p.tealSoft, p.card);
      expect(_contrastRatio(p.primary, p.card), greaterThanOrEqualTo(4.5),
          reason: '$name primary on card');
      expect(_contrastRatio(p.primary, p.background), greaterThanOrEqualTo(4.5),
          reason: '$name primary on background');
      expect(_contrastRatio(p.primary, p.elevated), greaterThanOrEqualTo(4.5),
          reason: '$name primary on elevated');
      expect(_contrastRatio(p.primary, tealOverCard), greaterThanOrEqualTo(4.5),
          reason: '$name primary on tealSoft over card');

      final goldOverCard = Color.alphaBlend(p.goldSoft, p.card);
      expect(_contrastRatio(p.goldText, p.card), greaterThanOrEqualTo(4.5),
          reason: '$name goldText on card');
      expect(_contrastRatio(p.goldText, p.background), greaterThanOrEqualTo(4.5),
          reason: '$name goldText on background');
      expect(_contrastRatio(p.goldText, goldOverCard), greaterThanOrEqualTo(4.5),
          reason: '$name goldText on goldSoft over card');

      expect(_contrastRatio(p.onGold, p.gold), greaterThanOrEqualTo(4.5),
          reason: '$name onGold on gold');
      expect(_contrastRatio(p.error, p.card), greaterThanOrEqualTo(4.5),
          reason: '$name error on card');
      expect(_contrastRatio(p.hint, p.inputFill), greaterThanOrEqualTo(3.0),
          reason: '$name hint on inputFill');
    });
  }

  checkPaletteContrast('AppPalette.light', AppPalette.light);
  checkPaletteContrast('AppPalette.dark', AppPalette.dark);

  test('Dark analytics category colours have >= 5.7:1 contrast on dark card', () {
    const darkCard = Color(0xFF202B27);
    const darkCategoryColors = <String, Color>{
      'food': Color(0xFF5EE6BE),
      'housing': Color(0xFF35B596),
      'transport': Color(0xFF16C79A),
      'groceries': Color(0xFFA5E4CF),
      'bills': Color(0xFFD4AF6B),
      'education': Color(0xFFE8C98F),
      'health': Color(0xFF7FD1B5),
      'shopping': Color(0xFFCFEBE1),
      'entertainment': Color(0xFF5AB7A6),
      'other': Color(0xFFA6B5AE),
    };

    for (final entry in darkCategoryColors.entries) {
      expect(
        AnalyticsProvider.getCategoryColor(entry.key, dark: true),
        entry.value,
      );
      expect(
        _contrastRatio(entry.value, darkCard),
        greaterThanOrEqualTo(5.7),
        reason: 'Dark analytics ${entry.key} on card',
      );
    }
  });
}
