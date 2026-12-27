import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Exact Brand Identity Palette sampled from Kurly Logo (#002726) + Video Editorial Palette
  static const Color primary = Color(0xFF002726);
  static const Color primaryDark = Color(0xFF001A19);
  static const Color primaryLight = Color(0xFF0B4B46);
  static const Color secondary = Color(0xFF148F77);
  static const Color secondaryLight = Color(0xFFD7F3EB);
  static const Color mintTint = Color(0xFFECF9F4);
  static const Color warmAccent = Color(0xFFD4A34A);
  static const Color tertiary = Color(0xFF1F2937);

  // Clean Editorial Paper / Neutral Light Surfaces (Video-aligned)
  static const Color lightBackground = Color(0xFFF9F8F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF0F3F1);
  static const Color lightOutline = Color(0xFFDFDFDB);
  static const Color lightTextPrimary = Color(0xFF131918);
  static const Color lightTextSecondary = Color(0xFF4F5957);

  // Deep Charcoal-Teal Dark Surfaces
  static const Color darkBackground = Color(0xFF071312);
  static const Color darkSurface = Color(0xFF0E1D1B);
  static const Color darkSurfaceVariant = Color(0xFF162B28);
  static const Color darkOutline = Color(0xFF233F3B);
  static const Color darkTextPrimary = Color(0xFFF3F7F5);
  static const Color darkTextSecondary = Color(0xFF9FB4AF);

  // Semantic Status Colors
  static const Color success = Color(0xFF0D8A62);
  static const Color warning = Color(0xFFD97706);
  static const Color info = Color(0xFF2563EB);
  static const Color error = Color(0xFFDC2626);
  static const Color goldStar = Color(0xFFEAB308);

  /// Kurly deep logo forest-teal hero gradient.
  static const LinearGradient brandHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF002726),
      Color(0xFF0B4B46),
    ],
  );
}
