/// Domain entity representing a client RSA-2048 keypair.
///
/// The keypair is generated on-device for the login flow. The public part is
/// sent to the server (so it can encrypt the response), while the private part
/// is used to decrypt the server's response. The keypair may be persisted in
/// secure storage so it survives app restarts.
class ClientKeyPairEntity {
  const ClientKeyPairEntity({
    required this.publicJwk,
    required this.fullJwk,
  });

  /// Public RSA key as a JSON Web Key map (`{kty, n, e, alg}`).
  ///
  /// Safe to send to the server — contains no private material.
  final Map<String, dynamic> publicJwk;

  /// Full RSA keypair as a JSON Web Key map, including private fields
  /// (`d`, `p`, `q`, `dp`, `dq`, `qi`).
  ///
  /// Used to decrypt the server's response. **Memory only — never persist.**
  final Map<String, dynamic> fullJwk;
}
