import 'package:jose/jose.dart';

/// Cryptographic algorithms used for JWE encryption of the verify-login-otp
/// request payload.
abstract final class JweConstants {
  JweConstants._();

  /// Key wrapping algorithm (RSA-OAEP with SHA-256).
  static const String keyAlgorithm = 'RSA-OAEP-256';

  /// Content encryption algorithm (AES-256 in GCM mode).
  static const String encryptionAlgorithm = 'A256GCM';
}

/// Encrypts payloads as JSON Web Encryption (JWE) compact serializations
/// using the server's RSA public key.
///
/// The payload is encrypted with a randomly generated content encryption key
/// (CEK) using [JweConstants.encryptionAlgorithm] (`A256GCM`). The CEK is then
/// wrapped (encrypted) with the recipient's RSA public key using
/// [JweConstants.keyAlgorithm] (`RSA-OAEP-256`). The result is a compact JWE
/// string that only the server (holder of the RSA private key) can decrypt.
class JweEncryptionService {
  const JweEncryptionService();

  /// Encrypts [payload] for the holder of the RSA private key matching
  /// [serverPublicKeyJwk].
  ///
  /// [serverPublicKeyJwk] must be a public RSA JWK map containing at least
  /// `kty`, `n` and `e` (as returned by `/auth/public-key`).
  ///
  /// The `alg` field from the server's JWK (e.g. `RS256`, which describes the
  /// key's *signing* purpose) is intentionally stripped before constructing
  /// the [JsonWebKey]. The `jose` package's `_getAlgorithm` rejects any key
  /// whose `alg` differs from the key-wrapping algorithm passed to
  /// `addRecipient` — so leaving `RS256` in would cause an `ArgumentError`
  /// when wrapping with `RSA-OAEP-256`. The wrapping algorithm is supplied
  /// explicitly via [JweConstants.keyAlgorithm] instead.
  ///
  /// Returns the JWE compact serialization string
  /// (`<protected>.<encrypted_key>.<iv>.<ciphertext>.<tag>`).
  ///
  /// Throws a [StateError] if encryption fails.
  Future<String> encrypt({
    required String payload,
    required Map<String, dynamic> serverPublicKeyJwk,
  }) async {
    try {
      // Build a public-only JWK without `alg` so the key-wrapping algorithm
      // passed to `addRecipient` is not rejected by `JsonWebKey`.
      final recipientKey = JsonWebKey.fromJson({
        'kty': serverPublicKeyJwk['kty'],
        'n': serverPublicKeyJwk['n'],
        'e': serverPublicKeyJwk['e'],
      });

      final builder = JsonWebEncryptionBuilder()
        ..stringContent = payload
        ..encryptionAlgorithm = JweConstants.encryptionAlgorithm
        ..addRecipient(recipientKey, algorithm: JweConstants.keyAlgorithm);

      final jwe = builder.build();
      return jwe.toCompactSerialization();
    } catch (e) {
      throw StateError('JWE encryption failed: $e');
    }
  }

  /// Decrypts a JWE compact serialization [jwe] using the recipient's full
  /// (private) RSA keypair [clientPrivateKeyJwk].
  ///
  /// [clientPrivateKeyJwk] must be a full RSA JWK map containing the private
  /// fields (`d`, `p`, `q`, `dp`, `dq`, `qi`) — i.e. the `fullJwk` from
  /// [ClientKeyPairEntity].
  ///
  /// The `alg` field is stripped before constructing the [JsonWebKey]. The
  /// client keypair is generated with `alg: "RSA-OAEP-256"` so it matches the
  /// JWE header's key-wrapping algorithm. Stripping `alg` here avoids any
  /// mismatch if the persisted JWK carries a different algorithm value.
  ///
  /// Returns the decrypted payload as a parsed JSON object.
  ///
  /// Throws a [StateError] if decryption fails.
  Future<Map<String, dynamic>> decrypt({
    required String jwe,
    required Map<String, dynamic> clientPrivateKeyJwk,
  }) async {
    try {
      // Strip `alg` so the key is not rejected by `usableForAlgorithm` during
      // key-store lookup. The wrapping algorithm is taken from the JWE header.
      final keyJwk = Map<String, dynamic>.from(clientPrivateKeyJwk)
        ..remove('alg');

      final privateKey = JsonWebKey.fromJson(keyJwk);

      final keyStore = JsonWebKeyStore()..addKey(privateKey);

      final encrypted = JsonWebEncryption.fromCompactSerialization(jwe);
      final payload = await encrypted.getPayload(keyStore);

      // ignore: avoid_print
      print('─── DECRYPTED RESPONSE ────────────────────────────');
      // ignore: avoid_print
      print(payload.stringContent);
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');

      return payload.jsonContent as Map<String, dynamic>;
    } catch (e) {
      throw StateError('JWE decryption failed: $e');
    }
  }
}
