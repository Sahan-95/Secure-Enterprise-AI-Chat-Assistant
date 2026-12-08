/// Domain entity representing an authenticated user.
class AuthUserEntity {
  const AuthUserEntity({
    required this.sub,
    required this.companyId,
    required this.companyName,
    required this.role,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.maxTokens,
    this.usedTokens,
    this.remainingTokens,
    this.profileCompleted,
  });

  final String sub;
  final String companyId;
  final String companyName;
  final String role;
  final String email;
  final String firstName;
  final String lastName;

  final int? maxTokens;
  final int? usedTokens;
  final int? remainingTokens;
  final bool? profileCompleted;

  String get fullName => '$firstName $lastName';
}

/// Domain entity returned after a successful OTP verification.
class VerifyLoginOtpEntity {
  const VerifyLoginOtpEntity({
    required this.user,
    this.e2eKey,
    required this.accessToken,
    required this.refreshToken,
    this.expiresAt,
  });

  final AuthUserEntity user;
  final String? e2eKey;
  final String accessToken;
  final String refreshToken;

  /// Absolute expiry time of the access token, parsed from the backend's
  /// `expires_at` ISO 8601 string. When `null`, [AuthTokenStorage] falls
  /// back to its 15-minute default.
  final DateTime? expiresAt;
}
