import 'package:flutter/material.dart';

/// SkyWatch dark-aviation color palette.
///
/// All values are opaque ARGB constants. Gradients are provided as
/// ready-to-use [LinearGradient]s so screens stay visually consistent.
abstract final class AppColors {
  // ---- Core palette (per SkyWatch design spec) ----

  /// Deep charcoal app background.
  static const Color background = Color(0xFF101112);

  /// Card / surface background, slightly lighter than [background].
  static const Color surface = Color(0xFF1B1D1E);

  /// Primary brand teal.
  static const Color primary = Color(0xFF007961);

  /// Accent mint used for highlights and live indicators.
  static const Color accent = Color(0xFF65EBC3);

  /// Primary text color.
  static const Color primaryText = Color(0xFFFFFFFF);

  /// Secondary / muted text color.
  static const Color secondaryText = Color(0xFFB7BFBC);

  /// Subtle border / divider color.
  static const Color border = Color(0xFF343939);

  // ---- Extended palette ----

  /// Elevated surface (e.g. inputs inside cards).
  static const Color surfaceElevated = Color(0xFF242728);

  /// Color rendered on top of [primary] / [accent].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// Muted hint text color.
  static const Color hint = Color(0xFF969F9D);

  /// Disabled control color.
  static const Color disabled = Color(0xFF4A5A6E);

  /// Error / destructive color.
  static const Color error = Color(0xFFFF5470);

  /// Success color.
  static const Color success = Color(0xFF22C55E);

  /// Warning color.
  static const Color warning = Color(0xFFFFB020);

  /// Slightly darker charcoal used at the edges of the background gradient.
  static const Color backgroundDeep = Color(0xFF101112);

  /// Slightly lighter charcoal used at the top of the background gradient.
  static const Color backgroundRaised = Color(0xFF101112);

  // ---- Gradients ----

  /// Full-screen dark aviation background gradient.
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[backgroundRaised, background, backgroundDeep],
  );

  /// Primary brand gradient (teal -> brighter teal).
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF007961), primary, Color(0xFF007961)],
  );

  /// Accent gradient (mint -> teal).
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
