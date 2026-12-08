import '../../core/network/api_result.dart';
import '../entities/server_public_key_entity.dart';
import '../repositories/auth_repository.dart';

/// Fetches the server's public RSA key used for cryptographic operations.
class GetServerPublicKeyUseCase {
  const GetServerPublicKeyUseCase(this._repository);

  final AuthRepository _repository;

  Future<ApiResult<ServerPublicKeyEntity>> call() {
    return _repository.getServerPublicKey();
  }
}
