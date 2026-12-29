import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_hub/core/theme/app_colors.dart';
import 'package:job_hub/core/theme/app_theme.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + 0.05) / (second + 0.05)
      : (second + 0.05) / (first + 0.05);
}

void main() {
  test('core text and action colors meet 4.5:1 contrast', () {
    final dark = AppTheme.darkTheme.colorScheme;
    final pairs = <(Color, Color)>[
      (AppColors.textPrimary, AppColors.backgroundWhite),
      (AppColors.textSecondary, AppColors.backgroundWhite),
      (AppColors.textMuted, AppColors.backgroundWhite),
      (AppColors.primaryBlue, Colors.white),
      (AppColors.error, Colors.white),
      (dark.onSurface, dark.surface),
      (dark.error, dark.surface),
      (dark.onPrimary, dark.primary),
    ];
    for (final (foreground, background) in pairs) {
      expect(contrast(foreground, background), greaterThanOrEqualTo(4.5),
          reason: '$foreground on $background');
    }
  });
}
