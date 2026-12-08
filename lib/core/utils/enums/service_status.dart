/// Represents the operational status of an AI service shown on the services
/// list screen.
enum ServiceStatus {
  /// Service is fully operational and available for use.
  active,

  /// Service is temporarily paused and cannot be launched.
  paused,

  /// Service is stopped or unavailable.
  stopped,
}
