import 'package:flutter/material.dart';

/// Shared Luxury Midnight & Champagne Gold design tokens and helpers
/// used across all screens for a cohesive premium dark-mode experience.
class LuxuryDesign {
  static const Color bgDeep = Color(0xFF070B14);
  static const Color bgMid = Color(0xFF0D1424);
  static const Color glassFill = Color(0xFF131C31);
  static const Color glassFillAlt = Color(0xFF17223B);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldBright = Color(0xFFF3D06B);
  static const Color emerald = Color(0xFF10B981);
  static const Color amberWarm = Color(0xFFF59E0B);
  static const Color rubySoft = Color(0xFFFB7185);
  static const Color skySapphire = Color(0xFF38BDF8);
  static const Color textSilver = Color(0xFFCBD5E1);
  static const Color textMuted = Color(0xFF94A3B8);

  static const LinearGradient pageGradient = LinearGradient(
    colors: [bgDeep, bgMid, bgDeep],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [gold, goldBright],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static BoxDecoration glassCard({
    Color? borderColor,
    double borderWidth = 1.0,
    double radius = 20,
    Gradient? gradient,
    Color? fillColor,
  }) {
    return BoxDecoration(
      color: gradient == null
          ? (fillColor ?? glassFill.withValues(alpha: 0.82))
          : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? Colors.white.withValues(alpha: 0.10),
        width: borderWidth,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.32),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  /// Translate common API tier/level tokens into crisp Arabic.
  static String localizeLevel(String? level) {
    switch (level?.trim().toUpperCase()) {
      case 'HIGH':
        return 'عالية';
      case 'MEDIUM':
      case 'MODERATE':
        return 'متوسطة';
      case 'LOW':
        return 'منخفضة';
      case 'VERY_HIGH':
        return 'مرتفعة جداً';
      default:
        return level ?? 'غير محدد';
    }
  }
}
