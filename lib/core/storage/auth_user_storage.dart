import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/auth_user_entity.dart';

/// Keys used to persist authenticated user profile fields.
abstract final class _AuthUserKeys {
  const _AuthUserKeys._();

  static const String user = 'auth_user';
}

/// Persistent storage for the authenticated user's profile.
///
/// Uses [FlutterSecureStorage] so profile data is encrypted at rest.
class AuthUserStorage {
  const AuthUserStorage(this._storage);

  final FlutterSecureStorage _storage;

  /// Persists the authenticated user profile.
  Future<void> saveUser(AuthUserEntity user) async {
    await _storage.write(
      key: _AuthUserKeys.user,
      value: jsonEncode(_userToJson(user)),
    );
  }

  /// Returns the stored user profile, or `null` if none exists.
  Future<AuthUserEntity?> readUser() async {
    final json = await _storage.read(key: _AuthUserKeys.user);
    if (json == null || json.isEmpty) {
      return null;
    }

    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return _userFromJson(map);
    } catch (_) {
      await clearUser();
      return null;
    }
  }

  /// Deletes the stored user profile. Call this on sign-out.
  Future<void> clearUser() async {
    await _storage.delete(key: _AuthUserKeys.user);
  }

  Map<String, dynamic> _userToJson(AuthUserEntity user) {
    return {
      'sub': user.sub,
      'company_id': user.companyId,
      'company_name': user.companyName,
      'role': user.role,
      'email': user.email,
      'first_name': user.firstName,
      'last_name': user.lastName,
      'max_tokens': user.maxTokens,
      'used_tokens': user.usedTokens,
      'remaining_tokens': user.remainingTokens,
      'profile_completed': user.profileCompleted,
    };
  }

  AuthUserEntity _userFromJson(Map<String, dynamic> json) {
    return AuthUserEntity(
      sub: json['sub'] as String,
      companyId: json['company_id'] as String,
      companyName: json['company_name'] as String,
      role: json['role'] as String,
      email: json['email'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      maxTokens: json['max_tokens'] as int?,
      usedTokens: json['used_tokens'] as int?,
      remainingTokens: json['remaining_tokens'] as int?,
      profileCompleted: json['profile_completed'] as bool?,
    );
  }
}
