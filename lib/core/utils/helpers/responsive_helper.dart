import 'package:flutter/material.dart';

/// Phone-only responsive helper.
///
/// This helper is designed for mobile apps that only target phones.
/// It uses proportional scaling based on screen dimensions, with
/// optional min/max clamps to prevent values from becoming too small
/// on tiny devices or too large on big phones.
abstract final class ResponsiveHelper {
  ResponsiveHelper._();

  /// Base design width used for proportional scaling (iPhone 14 Pro / standard).
  static const double _baseDesignWidth = 393.0;

  /// Base design height used for proportional scaling.
  static const double _baseDesignHeight = 852.0;

  /// Small phone breakpoint (e.g., iPhone SE, mini).
  static const double _smallPhoneWidth = 375.0;

  /// Large phone breakpoint (e.g., iPhone Pro Max, large Android).
  static const double _largePhoneWidth = 430.0;

  /// Returns the current screen size.
  static Size _size(BuildContext context) => MediaQuery.sizeOf(context);

  /// Returns the current screen width.
  static double width(BuildContext context) => _size(context).width;

  /// Returns the current screen height.
  static double height(BuildContext context) => _size(context).height;

  /// Scales a [value] proportionally to the screen width.
  ///
  /// Example: If the design uses 24px on a 393px wide screen, this returns
  /// the equivalent value for the current screen width.
  static double w(BuildContext context, double value) {
    return value * (width(context) / _baseDesignWidth);
  }

  /// Scales a [value] proportionally to the screen height.
  static double h(BuildContext context, double value) {
    return value * (height(context) / _baseDesignHeight);
  }

  /// Scales a [value] using the smaller of width/height scale factors.
  ///
  /// Useful for things like icons, circular indicators, or font sizes
  /// that should stay balanced on very tall or very wide phones.
  static double r(BuildContext context, double value) {
    final widthScale = width(context) / _baseDesignWidth;
    final heightScale = height(context) / _baseDesignHeight;
    return value * (widthScale < heightScale ? widthScale : heightScale);
  }

  /// Returns a value based on the current phone size category.
  ///
  /// [small] is used for phones narrower than 375px.
  /// [medium] is used for phones between 375px and 430px.
  /// [large] is used for phones wider than 430px.
  static T value<T>({
    required BuildContext context,
    required T small,
    required T medium,
    required T large,
  }) {
    final screenWidth = width(context);

    if (screenWidth >= _largePhoneWidth) {
      return large;
    }

    if (screenWidth >= _smallPhoneWidth) {
      return medium;
    }

    return small;
  }

  /// Returns proportional horizontal padding clamped to a reasonable range.
  ///
  /// Uses 6% of screen width by default, clamped between 16 and 32 logical
  /// pixels so it never looks too tight or too loose.
  static double horizontalPadding(BuildContext context) {
    return (width(context) * 0.06).clamp(16.0, 32.0);
  }

  /// Returns proportional vertical spacing clamped to a reasonable range.
  static double verticalSpacing(BuildContext context, {double factor = 0.02}) {
    return (height(context) * factor).clamp(8.0, 32.0);
  }

  /// Returns true if the screen is considered a small phone.
  static bool isSmallPhone(BuildContext context) {
    return width(context) < _smallPhoneWidth;
  }

  /// Returns true if the screen is considered a medium phone.
  static bool isMediumPhone(BuildContext context) {
    final screenWidth = width(context);
    return screenWidth >= _smallPhoneWidth && screenWidth < _largePhoneWidth;
  }

  /// Returns true if the screen is considered a large phone.
  static bool isLargePhone(BuildContext context) {
    return width(context) >= _largePhoneWidth;
  }
}
