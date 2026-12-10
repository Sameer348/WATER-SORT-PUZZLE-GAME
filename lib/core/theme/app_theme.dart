import 'package:flutter/material.dart';

import '../../game/models/level.dart';

/// Central design tokens: colours, gradients, radii and text styles.
class AppColors {
  AppColors._();

  static const Color night = Color(0xFF0E1030);
  static const Color deep = Color(0xFF181B4A);
  static const Color surface = Color(0x1FFFFFFF);
  static const Color surfaceStrong = Color(0x33FFFFFF);
  static const Color stroke = Color(0x40FFFFFF);
  static const Color text = Color(0xFFF7F8FF);
  static const Color textDim = Color(0xB3E6E9FF);
  static const Color accent = Color(0xFF5CE1E6);
  static const Color accent2 = Color(0xFFB57BFF);
  static const Color gold = Color(0xFFFFCF5A);
  static const Color danger = Color(0xFFFF6B7D);
  static const Color success = Color(0xFF6BF2B0);

  static const LinearGradient primaryButton = LinearGradient(
    colors: [Color(0xFF41D6E8), Color(0xFF7B7CFF), Color(0xFFC36BFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldButton = LinearGradient(
    colors: [Color(0xFFFFE08A), Color(0xFFFFB443)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient logo = LinearGradient(colors: [Color(0xFF7DF9FF), Color(0xFFA98BFF), Color(0xFFFF8AD8)]);
}

/// Background gradients – one per difficulty tier, so progress feels like a
/// journey through different "lights".
class Backgrounds {
  Backgrounds._();

  static const List<List<Color>> tiers = [
    [Color(0xFF14204F), Color(0xFF1E3E7A), Color(0xFF2B6C8F)], // dawn lagoon
    [Color(0xFF1B1446), Color(0xFF3A2A7A), Color(0xFF5E3D8F)], // lavender
    [Color(0xFF0F2A3D), Color(0xFF145060), Color(0xFF1E7A72)], // deep teal
    [Color(0xFF2A1035), Color(0xFF5A1F5C), Color(0xFF8A3A6A)], // berry dusk
    [Color(0xFF101A33), Color(0xFF23315E), Color(0xFF3F3F7A)], // midnight
    [Color(0xFF2A1A0E), Color(0xFF5A3417), Color(0xFF8A5A2A)], // amber master
  ];

  static List<Color> forDifficulty(Difficulty d) => tiers[d.index];
  static const List<Color> menu = [Color(0xFF0E1030), Color(0xFF241D5E), Color(0xFF3B2C7E)];
}

class AppText {
  AppText._();

  static const TextStyle display = TextStyle(
    fontSize: 44,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.5,
    color: AppColors.text,
    height: 1.0,
  );
  static const TextStyle title = TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text);
  static const TextStyle heading = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text);
  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textDim,
    height: 1.4,
  );
  static const TextStyle button = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    color: Colors.white,
    letterSpacing: 0.4,
  );
  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textDim,
    letterSpacing: 1.2,
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.accent2, brightness: Brightness.dark),
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.night,
    textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    splashFactory: InkRipple.splashFactory,
  );
}
