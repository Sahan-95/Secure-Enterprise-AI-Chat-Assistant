/// Domain entity representing the server's public RSA key.
///
/// The key is fetched once from the backend and persisted securely so it can
/// be reused for cryptographic operations (e.g. verifying/decrypting tokens)
/// without re-fetching on every request.
class ServerPublicKeyEntity {
  const ServerPublicKeyEntity({
    required this.alg,
    required this.kty,
    required this.n,
    required this.e,
  });

  /// Algorithm intended for use with the key (e.g. "RS256").
  final String alg;

  /// Key type (e.g. "RSA").
  final String kty;

  /// RSA modulus (base64url-encoded, no padding).
  final String n;

  /// RSA public exponent (e.g. "AQAB").
  final String e;
}
