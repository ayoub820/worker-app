import 'package:flutter/material.dart';

/// Central colour system for IAS Safety App.
/// Follows Material-3 tonal pairs + semantic safety colours.
class AppColors {
  AppColors._();

  /* ------------------------ Core brand palette ------------------------ */
  static const Color primary = Color(0xFF005CB9); // safety blue
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFD6E4FF);
  static const Color onPrimaryContainer = Color(0xFF001B3F);

  static const Color secondary = Color(0xFF56C4D3); // teal accent
  static const Color onSecondary = Color(0xFF00363A);
  static const Color secondaryContainer = Color(0xFFAFECF3);
  static const Color onSecondaryContainer = Color(0xFF002023);

  static const Color tertiary = Color(0xFF7D5260); // muted plum
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFFFFD8E4);
  static const Color onTertiaryContainer = Color(0xFF31111D);

  /* ------------------------ Neutrals (Material-3) --------------------- */
  static const Color surface = Color(0xFFF8F9FF);
  static const Color onSurface = Color(0xFF1B1B1F);
  static const Color surfaceVariant = Color(0xFFE2E2EC);
  static const Color onSurfaceVariant = Color(0xFF45464F);

  static const Color background = Color(0xFFF8F9FF);
  static const Color onBackground = Color(0xFF1B1B1F);

  /* ------------------------ Semantic safety colours ------------------- */
  static const Color success = Color(0xFF4CAF50); // excellent > 80
  static const Color onSuccess = Colors.white;

  static const Color warning = Color(0xFFFF9800); // 50-80 range
  static const Color onWarning = Colors.black87;

  static const Color danger = Color(0xFFD32F2F); // critical < 50
  static const Color onDanger = Colors.white;

  static const Color info = Color(0xFF2196F3);
  static const Color onInfo = Colors.white;

  /* ------------------------ Chart palette ----------------------------- */
  static const Color chartPpe = Color(0xFFE53935);
  static const Color chartPosture = Color(0xFFFF9800);
  static const Color chartGrid = Color(0x1F000000);

  /* ------------------------ Dark-mode overrides ----------------------- */
  static const Color darkSurface = Color(0xFF121212);
  static const Color darkPrimary = Color(0xFF92C1FF);

  /* ------------------------ Helper mappers ---------------------------- */
  /// Map safety score → semantic colour.
  static Color scoreColor(double score) => score > 80
      ? success
      : score > 50
      ? warning
      : danger;

  /// Map alert severity → colour.
  static Color severityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return danger;
      case 'high':
        return danger.withValues(alpha: 0.9);
      case 'medium':
        return warning;
      case 'low':
        return info;
      default:
        return Colors.grey;
    }
  }
}
