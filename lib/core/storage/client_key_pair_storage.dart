import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/entities/client_key_pair_entity.dart';

/// Keys used to persist the client RSA keypair components.
abstract final class _ClientKeyPairKeys {
  const _ClientKeyPairKeys._();

  static const String publicJwk = 'client_public_key_jwk';
  static const String fullJwk = 'client_full_key_jwk';
}

/// Persistent, encrypted storage for the client's RSA keypair.
///
/// Uses [FlutterSecureStorage] so the key material is encrypted at rest
/// (Keychain on iOS/macOS, Keystore on Android). Both the public and private
/// parts of the keypair are persisted so they survive app restarts and can
/// be reused for decrypting server responses.
class ClientKeyPairStorage {
  const ClientKeyPairStorage(this._storage);

  final FlutterSecureStorage _storage;

  /// Persists the full [ClientKeyPairEntity] (public + private JWKs).
  Future<void> save(ClientKeyPairEntity keyPair) async {
    await Future.wait([
      _storage.write(
        key: _ClientKeyPairKeys.publicJwk,
        value: jsonEncode(keyPair.publicJwk),
      ),
      _storage.write(
        key: _ClientKeyPairKeys.fullJwk,
        value: jsonEncode(keyPair.fullJwk),
      ),
    ]);
  }

  /// Returns the stored keypair, or `null` if none has been persisted yet.
  Future<ClientKeyPairEntity?> read() async {
    final publicJwkJson = await _storage.read(key: _ClientKeyPairKeys.publicJwk);
    final fullJwkJson = await _storage.read(key: _ClientKeyPairKeys.fullJwk);

    if (publicJwkJson == null || fullJwkJson == null) {
      return null;
    }

    try {
      final publicJwk = jsonDecode(publicJwkJson) as Map<String, dynamic>;
      final fullJwk = jsonDecode(fullJwkJson) as Map<String, dynamic>;

      return ClientKeyPairEntity(
        publicJwk: publicJwk,
        fullJwk: fullJwk,
      );
    } catch (_) {
      // If stored data is corrupt, clear it so a fresh keypair can be made.
      await clear();
      return null;
    }
  }

  /// Deletes all stored keypair components.
  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _ClientKeyPairKeys.publicJwk),
      _storage.delete(key: _ClientKeyPairKeys.fullJwk),
    ]);
  }
}
