import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:jose/jose.dart';

import '../../domain/entities/client_key_pair_entity.dart';
import '../storage/client_key_pair_storage.dart';

/// Generates a client RSA-2048 keypair and keeps it in secure storage.
///
/// The keypair is generated **once** in the background as soon as the login
/// screen is reached (via [ensureKeyPair]). RSA key generation is pure-Dart
/// CPU work (via `pointycastle`, used by the `jose` package), so it runs in a
/// background isolate through [compute] — it never blocks the UI thread and
/// does not interfere with concurrent API calls.
///
/// A [Completer] makes the operation idempotent: any caller that awaits
/// [ensureKeyPair] while generation is already in flight shares the same
/// result, so the keypair is generated at most once per process lifetime.
///
/// The keypair is persisted in [ClientKeyPairStorage] (Keychain/Keystore)
/// and reused across app sessions; a new keypair is only generated when no
/// stored one is present or when the stored one is incompatible with the
/// required JWE key-wrapping algorithm.
class ClientKeyPairManager {
  /// Generates a full RSA-2048 keypair in a background isolate and returns
  /// its JWK representation.
  ///
  /// Runs via [compute] so the expensive RSA key generation never blocks the
  /// UI isolate. The function must be a top-level/static so it can be sent to
  /// the isolate.
  static Future<ClientKeyPairEntity> _generateKeyPair(void _) async {
    // Generate the RSA key for JWE key wrapping (RSA-OAEP-256), not for
    // signing (RS256). Using RS256 marks the key for signing and causes the
    // jose package to reject it when decrypting a response whose JWE header
    // declares alg: RSA-OAEP-256.
    final key = JsonWebKey.generate('RSA-OAEP-256', keyBitLength: 2048);
    final fullJwk = Map<String, dynamic>.from(key.toJson());

    // Build the public-only JWK by stripping private fields.
    final publicJwk = Map<String, dynamic>.from(fullJwk)
      ..remove('d')
      ..remove('p')
      ..remove('q')
      ..remove('dp')
      ..remove('dq')
      ..remove('qi')
      ..remove('oth');

    return ClientKeyPairEntity(publicJwk: publicJwk, fullJwk: fullJwk);
  }

  ClientKeyPairManager(this._storage);

  final ClientKeyPairStorage _storage;

  // The in-memory keypair. Null until generated/restored (or after consumption).
  ClientKeyPairEntity? _keyPair;

  // Guards the in-flight generation so concurrent callers coalesce.
  Completer<ClientKeyPairEntity>? _generateCompleter;

  /// Ensures a client keypair is available, restoring it from secure storage
  /// or generating it in a background isolate if needed.
  ///
  /// - Returns the cached keypair immediately when one is already in memory.
  /// - Otherwise reads the persisted keypair from secure storage. If the
  ///   persisted keypair was generated with an old algorithm (e.g. `RS256`
  ///   for signing), it is discarded and a fresh `RSA-OAEP-256` keypair is
  ///   generated.
  /// - Otherwise kicks off (or joins) a single background generation and
  ///   awaits its result.
  ///
  /// Safe to call from multiple places concurrently; generation happens at
  /// most once until the keypair is consumed or invalidated.
  Future<ClientKeyPairEntity> ensureKeyPair() async {
    // 1. Prefer the already-generated keypair.
    final existing = _keyPair;
    if (existing != null) {
      return existing;
    }

    // 2. Prefer the in-flight generation so concurrent callers coalesce.
    final inFlight = _generateCompleter;
    if (inFlight != null) {
      return inFlight.future;
    }

    // 3. Prefer the persisted keypair (avoids regeneration across sessions).
    //    Discard any keypair that is not suitable for JWE key wrapping.
    final cached = await _storage.read();
    if (cached != null && _isValidKeyPair(cached)) {
      _keyPair = cached;
      return cached;
    }

    // 4. No keypair yet — start a background generation. The Completer is
    //    set synchronously before awaiting so that concurrent callers see it.
    final completer = Completer<ClientKeyPairEntity>();
    _generateCompleter = completer;

    try {
      final keyPair = await compute(_generateKeyPair, null);
      _keyPair = keyPair;
      await _storage.save(keyPair);
      completer.complete(keyPair);
      return keyPair;
    } catch (e) {
      completer.completeError(
        StateError('Failed to generate client keypair: $e'),
      );
      rethrow;
    } finally {
      _generateCompleter = null;
    }
  }

  /// Returns true when the persisted keypair can be used for JWE key wrapping.
  ///
  /// Old keypairs generated with `alg: RS256` must be discarded because the
  /// `jose` package rejects them when decrypting a JWE whose header declares
  /// `alg: RSA-OAEP-256`.
  bool _isValidKeyPair(ClientKeyPairEntity keyPair) {
    final alg = keyPair.fullJwk['alg'];
    return alg == 'RSA-OAEP-256';
  }

  /// Returns whether a keypair is currently available in memory.
  bool get isReady => _keyPair != null;

  /// Takes possession of the keypair for single-use decryption and clears
  /// the in-memory reference.
  ///
  /// After this call the keypair is no longer available; subsequent calls to
  /// [ensureKeyPair] will generate a fresh one. Returns `null` if no keypair
  /// was generated.
  ClientKeyPairEntity? consumeKeyPair() {
    final keyPair = _keyPair;
    _keyPair = null;
    return keyPair;
  }

  /// Clears the in-memory keypair and deletes the persisted copy. Use this
  /// when the login flow is abandoned or on explicit logout — **not** after a
  /// successful login, because the persisted keypair is needed by
  /// [TokenRefreshInterceptor] to refresh the access token while the session
  /// is still active.
  Future<void> invalidate() async {
    _keyPair = null;
    _generateCompleter = null;
    await _storage.clear();
  }
}
