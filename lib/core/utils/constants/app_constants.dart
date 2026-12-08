import 'package:flutter/material.dart';
import '../helpers/responsive_helper.dart';

abstract final class AppConstants {
  AppConstants._();

  // ------------------------------------------------------------------
  // Fixed values (these should NOT scale with screen size)
  // ------------------------------------------------------------------

  /// Maximum content width for centered layouts.
  static const double maxContentWidth = 420.0;

  // ------------------------------------------------------------------
  // Radius values (fixed, but can be overridden per screen if needed)
  // ------------------------------------------------------------------

  static const double defaultRadius = 16.0;
  static const double smallRadius = 12.0;
  static const double buttonRadius = 16.0;

  // ------------------------------------------------------------------
  // Proportional spacing helpers (use these in build methods)
  // ------------------------------------------------------------------

  /// Horizontal screen padding (6% of screen width, clamped 16-32).
  static double horizontalPadding(BuildContext context) {
    return ResponsiveHelper.horizontalPadding(context);
  }

  /// Small vertical spacing (~1.5% of screen height, clamped 8-16).
  static double smallVerticalSpacing(BuildContext context) {
    return ResponsiveHelper.verticalSpacing(context, factor: 0.015);
  }

  /// Default vertical spacing (~2% of screen height, clamped 12-20).
  static double defaultVerticalSpacing(BuildContext context) {
    return ResponsiveHelper.verticalSpacing(context, factor: 0.02);
  }

  /// Medium vertical spacing (~3% of screen height, clamped 16-28).
  static double mediumVerticalSpacing(BuildContext context) {
    return ResponsiveHelper.verticalSpacing(context, factor: 0.03);
  }

  /// Large vertical spacing (~5% of screen height, clamped 20-40).
  static double largeVerticalSpacing(BuildContext context) {
    return ResponsiveHelper.verticalSpacing(context, factor: 0.05);
  }

  /// Extra large vertical spacing (~7% of screen height, clamped 28-52).
  static double extraLargeVerticalSpacing(BuildContext context) {
    return ResponsiveHelper.verticalSpacing(context, factor: 0.07);
  }

  /// Horizontal gap between inline items (~2% of screen width).
  static double smallHorizontalGap(BuildContext context) {
    return (ResponsiveHelper.width(context) * 0.015).clamp(4.0, 12.0);
  }

  /// Default horizontal gap between inline items (~3% of screen width).
  static double defaultHorizontalGap(BuildContext context) {
    return (ResponsiveHelper.width(context) * 0.03).clamp(8.0, 16.0);
  }
}
