import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hebrew_language_flutter/theme/app_theme.dart';

void main() {
  test('app bars keep status bar icons readable on each theme', () {
    expect(
      buildLightAppTheme()
          .appBarTheme
          .systemOverlayStyle
          ?.statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      buildDarkAppTheme()
          .appBarTheme
          .systemOverlayStyle
          ?.statusBarIconBrightness,
      Brightness.light,
    );
  });

  for (final entry in {
    'light': buildLightAppTheme(),
    'dark': buildDarkAppTheme(),
  }.entries) {
    test('${entry.key} section hero text is readable on its gradient', () {
      final tokens = entry.value.appTokens;
      final gradients = {
        'guide': tokens.accentHeroGradient(
          tokens.guideSecondaryAccent,
          tokens.guideAccent,
        ),
        'reading': tokens.accentHeroGradient(
          tokens.primaryAccent,
          tokens.readingAccent,
        ),
        'verbs': tokens.accentHeroGradient(
          tokens.verbAccentStrong,
          tokens.verbAccent,
        ),
      };

      for (final gradient in gradients.entries) {
        for (final color in gradient.value) {
          expect(
            _contrast(tokens.heroText, color),
            greaterThanOrEqualTo(4.5),
            reason: '${gradient.key} hero, $color',
          );
        }
      }
    });
  }

  test('light theme exposes semantic accent tokens', () {
    final tokens = buildLightAppTheme().appTokens;

    expect(tokens.successAccent, const Color(0xFF0F766E));
    expect(tokens.dangerAccent, const Color(0xFFB91C1C));
    expect(tokens.warningAccent, const Color(0xFFB45309));
    expect(tokens.vocabularyAccent, const Color(0xFF8C6A2A));
    expect(tokens.readingAccent, const Color(0xFF1D4ED8));
    expect(tokens.infoAccent, const Color(0xFF1D4ED8));
    expect(tokens.aiAccent, const Color(0xFF8C3E9F));
  });

  test('dark theme uses night-mode accent variants', () {
    final tokens = buildDarkAppTheme().appTokens;

    expect(tokens.successAccent, const Color(0xFF38B2A5));
    expect(tokens.dangerAccent, const Color(0xFFE06B65));
    expect(tokens.warningAccent, const Color(0xFFD6A451));
    expect(tokens.vocabularyAccent, const Color(0xFFC5965A));
    expect(tokens.readingAccent, const Color(0xFF7EA4F4));
    expect(tokens.infoAccent, const Color(0xFF7EA4F4));
    expect(tokens.aiAccent, const Color(0xFFD08AE3));
  });

  test('dark theme keeps verb image gradients legible behind black art', () {
    final tokens = buildDarkAppTheme().appTokens;
    final verbImageGradientColors = [
      tokens.verbImageGradientStart,
      tokens.verbImageGradientMiddle,
      tokens.verbImageGradientEnd,
    ];

    for (final color in verbImageGradientColors) {
      expect(_contrastWithBlack(color), greaterThanOrEqualTo(7));
    }
  });
}

double _contrastWithBlack(Color color) {
  return (color.computeLuminance() + 0.05) / 0.05;
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}
