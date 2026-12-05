import 'package:flutter/material.dart';

/// SkyWatch dark-aviation color palette.
///
/// All values are opaque ARGB constants. Gradients are provided as
/// ready-to-use [LinearGradient]s so screens stay visually consistent.
abstract final class AppColors {
  // ---- Core palette (per SkyWatch design spec) ----

  /// Deep navy app background.
  static const Color background = Color(0xFF071426);

  /// Card / surface background, slightly lighter than [background].
  static const Color surface = Color(0xFF101E30);

  /// Primary brand blue.
  static const Color primary = Color(0xFF1677FF);

  /// Accent cyan used for highlights and live indicators.
  static const Color accent = Color(0xFF00D4FF);

  /// Primary text color.
  static const Color primaryText = Color(0xFFFFFFFF);

  /// Secondary / muted text color.
  static const Color secondaryText = Color(0xFF91A4BA);

  /// Subtle border / divider color.
  static const Color border = Color(0xFF22344B);

  // ---- Extended palette ----

  /// Elevated surface (e.g. inputs inside cards).
  static const Color surfaceElevated = Color(0xFF16273D);

  /// Color rendered on top of [primary] / [accent].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Muted hint text color.
  static const Color hint = Color(0xFF5C6E84);

  /// Disabled control color.
  static const Color disabled = Color(0xFF4A5A6E);

  /// Error / destructive color.
  static const Color error = Color(0xFFFF5470);

  /// Success color.
  static const Color success = Color(0xFF22C55E);

  /// Warning color.
  static const Color warning = Color(0xFFFFB020);

  /// Slightly darker navy used at the edges of the background gradient.
  static const Color backgroundDeep = Color(0xFF050E1C);

  /// Slightly lighter navy used at the top of the background gradient.
  static const Color backgroundRaised = Color(0xFF0B1B33);

  // ---- Gradients ----

  /// Full-screen dark aviation background gradient.
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[backgroundRaised, background, backgroundDeep],
  );

  /// Primary brand gradient (blue -> brighter blue).
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF2F8BFF), primary, Color(0xFF0A5FE0)],
  );

  /// Accent gradient (cyan -> blue).
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[accent, primary],
  );

  /// Subtle card surface gradient.
  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[surfaceElevated, surface],
  );
}
