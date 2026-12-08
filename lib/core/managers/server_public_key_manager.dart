import 'dart:async';
import '../../core/network/api_result.dart';
import '../../core/storage/server_public_key_storage.dart';
import '../../domain/entities/server_public_key_entity.dart';
import '../../domain/use_cases/get_server_public_key_use_case.dart';

/// Coordinates fetching, caching and exposing the server's public RSA key.
///
/// The key is fetched from the backend **every time** the login screen is
/// reached (via [ensurePublicKey]). The fetch runs as an asynchronous
/// [Future] on the platform thread pool — it never blocks the UI isolate and
/// does not interfere with other concurrent API calls (Dio multiplexes them).
///
/// A [Completer] makes the operation idempotent: any caller that awaits
/// [ensurePublicKey] while a fetch is already in flight will share the same
/// result, so concurrent calls result in a single network request. The
/// fetched key is persisted in [ServerPublicKeyStorage] (Keychain/Keystore)
/// so the latest server key is always available for cryptographic operations.
///
/// Callers that need the key for cryptographic work should `await`
/// [ensurePublicKey] before performing the operation — this guarantees the
/// freshest key is available without forcing every caller to re-trigger the
/// fetch.
class ServerPublicKeyManager {
  ServerPublicKeyManager(
    this._useCase,
    this._storage,
  );

  final GetServerPublicKeyUseCase _useCase;
  final ServerPublicKeyStorage _storage;

  // Guards the in-flight fetch so concurrent callers share a single result.
  Completer<ApiResult<ServerPublicKeyEntity>>? _fetchCompleter;

  /// Ensures the freshest server public key is available by fetching it from
  /// the backend every time this method is called.
  ///
  /// - Returns the in-flight fetch result if a request is already running.
  /// - Otherwise always calls `/auth/public-key`, persists the returned key,
  ///   and returns it.
  ///
  /// Safe to call from multiple places concurrently; the network is hit at
  /// most once for concurrent callers.
  Future<ApiResult<ServerPublicKeyEntity>> ensurePublicKey() async {
    // 1. Prefer the in-flight fetch so concurrent callers coalesce.
    final inFlight = _fetchCompleter;
    if (inFlight != null) {
      return inFlight.future;
    }

    // 2. Always fetch a fresh key from the backend. The Completer is set
    //    synchronously before awaiting so that concurrent callers see it.
    final completer = Completer<ApiResult<ServerPublicKeyEntity>>();
    _fetchCompleter = completer;

    // Run the fetch without awaiting here so it does not block the caller's
    // subsequent synchronous work; the returned future resolves when the
    // fetch completes.
    _performFetch(completer);

    return completer.future;
  }

  Future<void> _performFetch(
    Completer<ApiResult<ServerPublicKeyEntity>> completer,
  ) async {
    try {
      final result = await _useCase();

      // Persist the key for future sessions before completing so that
      // awaiting callers always see a durable result.
      if (result is ApiSuccess<ServerPublicKeyEntity>) {
        await _storage.save(result.data);
      }

      completer.complete(result);
    } catch (e) {
      completer.complete(
        const ApiFailureResult(
          ApiFailure(message: 'Failed to load server public key.'),
        ),
      );
    } finally {
      _fetchCompleter = null;
    }
  }

  /// Clears the cached key (memory + secure storage). The next call to
  /// [ensurePublicKey] will re-fetch from the backend.
  Future<void> invalidate() async {
    _fetchCompleter = null;
    await _storage.clear();
  }
}
