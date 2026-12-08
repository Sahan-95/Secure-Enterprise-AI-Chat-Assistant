import 'package:flutter/material.dart';

extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => theme.textTheme;

  ColorScheme get colorScheme => theme.colorScheme;

  Size get screenSize => MediaQuery.sizeOf(this);

  double get screenWidth => screenSize.width;

  double get screenHeight => screenSize.height;

  EdgeInsets get padding => MediaQuery.paddingOf(this);

  bool get isSmallScreen => screenWidth < 360;

  bool get isMediumScreen => screenWidth >= 360 && screenWidth < 600;

  bool get isLargeScreen => screenWidth >= 600;
}
