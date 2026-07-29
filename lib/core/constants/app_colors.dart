import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFB8860B);
  static const Color primaryLight = Color(0xFFD4AF37);
  static const Color primaryDark = Color(0xFF8B6508);

  static const Color secondary = Color(0xFF2C1810);
  static const Color secondaryLight = Color(0xFF4A2E1A);

  static const Color background = Color(0xFFFAF8F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F0E8);

  static const Color textPrimary = Color(0xFF1A1410);
  static const Color textSecondary = Color(0xFF6B5B45);
  static const Color textHint = Color(0xFFAA9E8C);

  static const Color divider = Color(0xFFE8E0D0);
  static const Color border = Color(0xFFD4C9B0);

  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFC62828);
  static const Color warning = Color(0xFFF57F17);

  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFEDD97A);
  static const Color black = Color(0xFF1A1410);
  static const Color white = Color(0xFFFFFFFF);

  static const Color shimmerBase = Color(0xFFE8E0D0);
  static const Color shimmerHighlight = Color(0xFFF5F0E8);

  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFD4AF37), Color(0xFFB8860B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF2C1810), Color(0xFF4A2E1A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
