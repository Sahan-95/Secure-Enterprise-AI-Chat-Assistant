import 'dart:convert';

import 'package:jose/jose.dart';

/// Decrypts JWE compact serializations encrypted with a symmetric e2e key
/// using the `dir` + `A256GCM` algorithm combination.
///
/// After successful login, the backend returns an e2e key (32-byte ASCII
/// string) that is used as the **direct** content encryption key (CEK) for
/// all subsequent API responses. The response body is a JWE compact
/// serialization wrapped in `{"encrypted_payload": "<jwe>"}`.
///
/// This is the symmetric counterpart of [JweEncryptionService], which handles
/// RSA-OAEP-256 key wrapping for the login flow. Once the e2e key is
/// established, all post-login REST responses use the lighter-weight `dir`
/// algorithm (no key wrapping — the e2e key IS the CEK).
class E2eDecryptionService {
  const E2eDecryptionService();

  /// Decrypts [encryptedPayload] (a JWE compact serialization) using
  /// [e2eKey] as the direct AES-256-GCM key.
  ///
  /// [e2eKey] must be the 32-byte ASCII string returned by the login flow.
  /// It is UTF-8 encoded and used directly as the symmetric key. For the JWK
  /// `k` parameter it is base64url-encoded without padding.
  ///
  /// The JWE header declares `alg: "dir"` and `enc: "A256GCM"`. With `dir`,
  /// there is no encrypted key segment — the e2e key itself is the CEK, and
  /// the content is decrypted with AES-256-GCM.
  ///
  /// Returns the decrypted payload as a parsed JSON map.
  ///
  /// Throws a [StateError] if decryption fails.
  Future<Map<String, dynamic>> decrypt({
    required String encryptedPayload,
    required String e2eKey,
  }) async {
    try {
      final keyBytes = utf8.encode(e2eKey);
      final key = JsonWebKey.fromJson({
        'kty': 'oct',
        'k': base64Url.encode(keyBytes).replaceAll('=', ''),
      });

      final keyStore = JsonWebKeyStore()..addKey(key);
      final jwe = JsonWebEncryption.fromCompactSerialization(encryptedPayload);
      final payload = await jwe.getPayload(keyStore);

      return payload.jsonContent as Map<String, dynamic>;
    } catch (e) {
      throw StateError('E2E decryption failed: $e');
    }
  }

  /// Decrypts a JWE compact serialization that wraps a plain string value.
  ///
  /// Some endpoints encrypt individual string fields (e.g.
  /// `first_message_preview`) rather than the whole response body. This
  /// helper returns the decrypted UTF-8 string.
  ///
  /// Throws a [StateError] if decryption fails.
  Future<String> decryptString({
    required String encryptedPayload,
    required String e2eKey,
  }) async {
    try {
      final keyBytes = utf8.encode(e2eKey);
      final key = JsonWebKey.fromJson({
        'kty': 'oct',
        'k': base64Url.encode(keyBytes).replaceAll('=', ''),
      });

      final keyStore = JsonWebKeyStore()..addKey(key);
      final jwe = JsonWebEncryption.fromCompactSerialization(encryptedPayload);
      final payload = await jwe.getPayload(keyStore);

      return payload.stringContent;
    } catch (e) {
      throw StateError('E2E string decryption failed: $e');
    }
  }
}
