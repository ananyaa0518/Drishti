import 'package:material_ui/material_ui.dart';

/// Centralized high-contrast color palette for Drishti.
/// Designed for low-vision legibility and clear semantic differentiation.
/// Essential information is never communicated using color alone.
abstract final class AppColors {
  // Brand / Primary (deep navy & bright amber accent for high contrast)
  static const Color primary = Color(0xFF0B3D91);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFDCE8FF);
  static const Color onPrimaryContainer = Color(0xFF072357);

  static const Color secondary = Color(0xFF8A4B00);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFFFE6C2);
  static const Color onSecondaryContainer = Color(0xFF3E1E00);

  static const Color accent = Color(0xFF005F56);
  static const Color onAccent = Color(0xFFFFFFFF);

  // Neutral surfaces
  static const Color background = Color(0xFFFAFBFD);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFEEF2F7);
  static const Color onBackground = Color(0xFF111827);
  static const Color onSurface = Color(0xFF111827);
  static const Color onSurfaceMuted = Color(0xFF4B5563);
  static const Color border = Color(0xFF94A3B8);
  static const Color borderStrong = Color(0xFF1E293B);

  // Semantic feedback colors (always paired with icon + text label)
  static const Color success = Color(0xFF166534);
  static const Color successContainer = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFF92400E);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color error = Color(0xFF991B1B);
  static const Color errorContainer = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF1E40AF);
  static const Color infoContainer = Color(0xFFDBEAFE);

  // High-contrast dark palette
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceVariant = Color(0xFF1F2937);
  static const Color darkOnSurface = Color(0xFFF9FAFB);
  static const Color darkOnSurfaceMuted = Color(0xFFD1D5DB);
  static const Color darkPrimary = Color(0xFFFFD166);
  static const Color darkOnPrimary = Color(0xFF0B1120);
  static const Color darkBorder = Color(0xFF6B7280);
}
