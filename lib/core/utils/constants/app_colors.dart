import 'package:flutter/material.dart';

abstract final class AppColors {
  AppColors._();

  /// Primary brand color (#e56000)
  static const Color primary = Color(0xFFE56000);

  /// Primary color with opacity variations
  static const Color primaryLight = Color(0xFFFFE5D4);
  static const Color primaryDark = Color(0xFFB84A00);

  /// Background colors
  static const Color background = Color(0xFFF9F9F9);
  static const Color surface = Color(0xFFFFFFFF);

  /// Text colors
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF666666);
  static const Color textTertiary = Color(0xFF999999);
  static const Color textHint = Color(0xFF9E8B82);

  /// Border colors
  static const Color border = Color(0xFFE5E5E5);
  static const Color inputBorder = Color(0xFFE8D5CC);

  /// Status colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE53935);
  static const Color errorLight = Color(0xFFFFE5E5);

  /// Link color
  static const Color link = Color(0xFFE56000);
}
