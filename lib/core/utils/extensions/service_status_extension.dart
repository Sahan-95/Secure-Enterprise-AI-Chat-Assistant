import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../enums/service_status.dart';

/// UI-related helpers for [ServiceStatus].
extension ServiceStatusExtension on ServiceStatus {
  /// Human-readable label shown on service cards.
  String get label {
    switch (this) {
      case ServiceStatus.active:
        return 'Active';
      case ServiceStatus.paused:
        return 'Paused';
      case ServiceStatus.stopped:
        return 'Stop';
    }
  }

  /// Background color used for the status chip.
  Color get chipBackgroundColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFFE6F9F1);
      case ServiceStatus.paused:
        return const Color(0xFFFFF8E1);
      case ServiceStatus.stopped:
        return const Color(0xFFFFEBEE);
    }
  }

  /// Text/foreground color used for the status chip.
  Color get chipForegroundColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFF2E7D5A);
      case ServiceStatus.paused:
        return const Color(0xFFB8860B);
      case ServiceStatus.stopped:
        return const Color(0xFFC62828);
    }
  }

  /// Card background color for the service tile.
  Color get cardBackgroundColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFFEFFFF7);
      case ServiceStatus.paused:
        return const Color(0xFFFFFBF0);
      case ServiceStatus.stopped:
        return const Color(0xFFFFF5F5);
    }
  }

  /// Card border color for the service tile.
  Color get cardBorderColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFFB8E8D2);
      case ServiceStatus.paused:
        return const Color(0xFFFFE0A3);
      case ServiceStatus.stopped:
        return const Color(0xFFFFCDD2);
    }
  }

  /// Primary text color used for titles and descriptions on the card.
  Color get textColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFF1B5E3B);
      case ServiceStatus.paused:
        return const Color(0xFF5D3A00);
      case ServiceStatus.stopped:
        return const Color(0xFF7F1D1D);
    }
  }

  /// Icon container background color.
  Color get iconBackgroundColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFFD1F5E3);
      case ServiceStatus.paused:
        return const Color(0xFFFFF0C2);
      case ServiceStatus.stopped:
        return const Color(0xFFFFE5E5);
    }
  }

  /// Icon color matching the status theme.
  Color get iconColor {
    switch (this) {
      case ServiceStatus.active:
        return const Color(0xFF2E7D5A);
      case ServiceStatus.paused:
        return AppColors.primary;
      case ServiceStatus.stopped:
        return const Color(0xFFC62828);
    }
  }

  /// Whether the service can be launched by the user.
  bool get isLaunchable => this == ServiceStatus.active;
}
