import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/entities/server_public_key_entity.dart';

/// Keys used to persist the server public key components.
abstract final class _ServerPublicKeyKeys {
  const _ServerPublicKeyKeys._();

  static const String alg = 'server_public_key_alg';
  static const String kty = 'server_public_key_kty';
  static const String n = 'server_public_key_n';
  static const String e = 'server_public_key_e';
}

/// Persistent, encrypted storage for the server's public RSA key.
///
/// Uses [FlutterSecureStorage] so the key material is encrypted at rest
/// (Keychain on iOS/macOS, Keystore on Android). The key is fetched once from
/// the backend and reused for cryptographic operations across app sessions.
class ServerPublicKeyStorage {
  const ServerPublicKeyStorage(this._storage);

  final FlutterSecureStorage _storage;

  /// Persists all components of the [ServerPublicKeyEntity].
  Future<void> save(ServerPublicKeyEntity key) async {
    await Future.wait([
      _storage.write(key: _ServerPublicKeyKeys.alg, value: key.alg),
      _storage.write(key: _ServerPublicKeyKeys.kty, value: key.kty),
      _storage.write(key: _ServerPublicKeyKeys.n, value: key.n),
      _storage.write(key: _ServerPublicKeyKeys.e, value: key.e),
    ]);
  }

  /// Returns the stored key, or `null` if none has been persisted yet.
  Future<ServerPublicKeyEntity?> read() async {
    final alg = await _storage.read(key: _ServerPublicKeyKeys.alg);
    final kty = await _storage.read(key: _ServerPublicKeyKeys.kty);
    final n = await _storage.read(key: _ServerPublicKeyKeys.n);
    final e = await _storage.read(key: _ServerPublicKeyKeys.e);

    if (alg == null || kty == null || n == null || e == null) {
      return null;
    }

    return ServerPublicKeyEntity(alg: alg, kty: kty, n: n, e: e);
  }

  /// Deletes all stored key components. Useful when the backend rotates keys.
  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _ServerPublicKeyKeys.alg),
      _storage.delete(key: _ServerPublicKeyKeys.kty),
      _storage.delete(key: _ServerPublicKeyKeys.n),
      _storage.delete(key: _ServerPublicKeyKeys.e),
    ]);
  }
}
