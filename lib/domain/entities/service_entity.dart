import 'package:flutter/material.dart';

import '../../core/utils/enums/service_status.dart';

/// Domain entity representing an AI service available to the user.
class ServiceEntity {
  const ServiceEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.status,
    required this.iconData,
    this.route,
  });

  /// Unique identifier for the service.
  final String id;

  /// Display name of the service.
  final String name;

  /// Short description shown on the service card.
  final String description;

  /// Current operational status of the service.
  final ServiceStatus status;

  /// Icon displayed at the top of the service card.
  final IconData? iconData;

  /// Optional navigation route to launch when the service is tapped.
  final String? route;

  /// Creates a copy of this entity with the given fields replaced.
  ServiceEntity copyWith({
    String? id,
    String? name,
    String? description,
    ServiceStatus? status,
    IconData? iconData,
    String? route,
  }) {
    return ServiceEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      status: status ?? this.status,
      iconData: iconData ?? this.iconData,
      route: route ?? this.route,
    );
  }
}
