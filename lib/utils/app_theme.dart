import 'package:flutter/material.dart';

class AppTheme {
  // Colors
  static const primaryColor = Color(0xFF6366F1);
  static const secondaryColor = Color(0xFF8B5CF6);
  static const backgroundColor = Color(0xFFF8F9FA);
  static const cardColor = Colors.white;
  static const successColor = Color(0xFF10B981);
  static const warningColor = Color(0xFFF59E0B);
  static const errorColor = Color(0xFFEF4444);
  static const textPrimary = Color(0xFF1F2937);
  static const textSecondary = Color(0xFF6B7280);
  static const dividerColor = Color(0xFFE5E7EB);

  // Fixed spacing (backward compatibility)
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;

  // Responsive spacing helpers
  static double paddingSmallResponsive(BuildContext context) => 
      MediaQuery.of(context).size.width * 0.02;
  static double paddingMediumResponsive(BuildContext context) => 
      MediaQuery.of(context).size.width * 0.04;
  static double paddingLargeResponsive(BuildContext context) => 
      MediaQuery.of(context).size.width * 0.06;

  // Fixed radius (backward compatibility)
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;

  // Responsive radius helpers
  static double radiusSmallResponsive(BuildContext context) => 
      MediaQuery.of(context).size.width * 0.02;
  static double radiusMediumResponsive(BuildContext context) => 
      MediaQuery.of(context).size.width * 0.03;
  static double radiusLargeResponsive(BuildContext context) => 
      MediaQuery.of(context).size.width * 0.04;

  // Shadows
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.05),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  // Responsive text size helpers
  static double textScaleFactor(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    // Base scale for 360dp width (typical small phone)
    if (width < 360) return 0.85;
    if (width < 400) return 0.95;
    if (width > 600) return 1.15;
    return 1.0;
  }

  static double fontSize(BuildContext context, double baseSize) {
    return baseSize * textScaleFactor(context);
  }

  // Fixed text styles (backward compatibility)
  static const TextStyle heading1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  static const TextStyle heading2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static const TextStyle heading3 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    color: textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    color: textPrimary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    color: textSecondary,
  );

  // Responsive text style helpers
  static TextStyle heading1Responsive(BuildContext context) => TextStyle(
    fontSize: fontSize(context, 28),
    fontWeight: FontWeight.bold,
    color: textPrimary,
  );

  static TextStyle heading2Responsive(BuildContext context) => TextStyle(
    fontSize: fontSize(context, 22),
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle heading3Responsive(BuildContext context) => TextStyle(
    fontSize: fontSize(context, 18),
    fontWeight: FontWeight.w600,
    color: textPrimary,
  );

  static TextStyle bodyLargeResponsive(BuildContext context) => TextStyle(
    fontSize: fontSize(context, 16),
    color: textPrimary,
  );

  static TextStyle bodyMediumResponsive(BuildContext context) => TextStyle(
    fontSize: fontSize(context, 14),
    color: textPrimary,
  );

  static TextStyle bodySmallResponsive(BuildContext context) => TextStyle(
    fontSize: fontSize(context, 12),
    color: textSecondary,
  );
}