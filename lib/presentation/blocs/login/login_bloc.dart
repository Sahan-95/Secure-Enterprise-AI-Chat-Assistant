import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/managers/client_key_pair_manager.dart';
import '../../../core/managers/server_public_key_manager.dart';
import '../../../core/network/api_result.dart';
import '../../../core/security/jwe_encryption_service.dart';
import '../../../core/storage/auth_token_storage.dart';
import '../../../core/storage/auth_user_storage.dart';
import '../../../core/utils/constants/app_strings.dart';
import '../../../domain/entities/client_key_pair_entity.dart';
import '../../../domain/entities/server_public_key_entity.dart';
import '../../../domain/use_cases/request_login_otp_use_case.dart';
import '../../../domain/use_cases/verify_login_otp_use_case.dart';
import 'login_event.dart';
import 'login_state.dart';

/// BLoC that handles the login OTP request and verification flow.
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(
    this._requestLoginOtpUseCase,
    this._verifyLoginOtpUseCase,
    this._tokenStorage,
    this._userStorage,
    this._serverPublicKeyManager,
    this._clientKeyPairManager,
    this._jweEncryptionService,
  ) : super(const LoginState()) {
    on<LoginStarted>(_onStarted);
    on<LoginEmailChanged>(_onEmailChanged);
    on<LoginSubmitted>(_onSubmitted);
    on<LoginOtpCodeChanged>(_onOtpCodeChanged);
    on<LoginOtpVerified>(_onOtpVerified);
    on<LoginOtpDialogDismissed>(_onOtpDialogDismissed);
    on<LoginAccountNotFoundDialogDismissed>(_onAccountNotFoundDialogDismissed);
  }

  final RequestLoginOtpUseCase _requestLoginOtpUseCase;
  final VerifyLoginOtpUseCase _verifyLoginOtpUseCase;
  final AuthTokenStorage _tokenStorage;
  final AuthUserStorage _userStorage;
  final ServerPublicKeyManager _serverPublicKeyManager;
  final ClientKeyPairManager _clientKeyPairManager;
  final JweEncryptionService _jweEncryptionService;

  /// Kicks off the background fetch of the server public key and the
  /// background generation of the ephemeral client keypair as soon as the
  /// login screen is reached.
  ///
  /// Both operations are fire-and-forget from the UI's perspective:
  /// - The server public key fetch runs on the platform thread pool (Dio).
  /// - The client keypair generation runs in a background isolate via
  ///   `compute` (pure-Dart RSA work via `pointycastle`).
  ///
  /// Neither blocks the UI isolate or interferes with concurrent API calls.
  /// Both managers are idempotent, so each operation happens at most once per
  /// process lifetime. The results are awaited lazily before the API calls
  /// that depend on them.
  Future<void> _onStarted(LoginStarted event, Emitter<LoginState> emit) async {
    // Start both background operations concurrently. Each is a no-op if
    // already in flight or complete.
    final serverKeyFuture = _serverPublicKeyManager.ensurePublicKey();
    final clientKeyPairFuture = _clientKeyPairManager.ensureKeyPair();

    final needsServerKey =
        !state.isServerPublicKeyReady && !state.isServerPublicKeyLoading;
    final needsClientKeyPair =
        !state.isClientKeyPairReady && !state.isClientKeyPairLoading;

    if (needsServerKey || needsClientKeyPair) {
      emit(
        state.copyWith(
          isServerPublicKeyLoading: needsServerKey,
          isClientKeyPairLoading: needsClientKeyPair,
        ),
      );
    }

    // Await both concurrently; failures are non-fatal — the login flow can
    // still proceed and the managers will retry on the next attempt.
    final results = await Future.wait([serverKeyFuture, clientKeyPairFuture]);

    final serverKeyResult = results[0] as ApiResult;
    final keyPairReady = results[1] != null;

    emit(
      state.copyWith(
        isServerPublicKeyLoading: false,
        isServerPublicKeyReady: serverKeyResult is ApiSuccess,
        isClientKeyPairLoading: false,
        isClientKeyPairReady: keyPairReady,
      ),
    );
  }

  void _onEmailChanged(LoginEmailChanged event, Emitter<LoginState> emit) {
    emit(state.copyWith(email: event.email, errorMessage: null));
  }

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    final email = state.email.trim();

    if (email.isEmpty) {
      emit(state.copyWith(errorMessage: 'Please enter your email address'));
      return;
    }

    // Ensure the server public key is available before any subsequent API
    // call. This is a no-op when the key is already cached (in memory or in
    // secure storage); otherwise it joins/starts the background fetch.
    if (!state.isServerPublicKeyReady) {
      emit(state.copyWith(isServerPublicKeyLoading: true));
      await _serverPublicKeyManager.ensurePublicKey();
      emit(state.copyWith(isServerPublicKeyLoading: false));
    }

    emit(
      state.copyWith(
        isLoading: true,
        errorMessage: null,
        showOtpDialog: false,
        showAccountNotFoundDialog: false,
      ),
    );

    final result = await _requestLoginOtpUseCase(email);

    result.when(
      success: (entity) {
        emit(
          state.copyWith(
            isLoading: false,
            isSuccess: true,
            showOtpDialog: true,
            showAccountNotFoundDialog: false,
            successMessage: entity.message,
            errorMessage: null,
          ),
        );
      },
      failure: (error) {
        final isAccountNotFound = _isAccountNotFoundError(error);
        emit(
          state.copyWith(
            isLoading: false,
            isSuccess: false,
            showOtpDialog: false,
            showAccountNotFoundDialog: isAccountNotFound,
            errorMessage: isAccountNotFound ? null : error.message,
            successMessage: null,
          ),
        );
      },
    );
  }

  /// Detects the "account not found" failure returned by the backend.
  ///
  /// The backend responds with HTTP 404 and `error.type = "Not Found"` when
  /// no account matches the provided email. We match on the status code and
  /// type first (most reliable) and fall back to the message text for safety.
  bool _isAccountNotFoundError(ApiFailure error) {
    if (error.statusCode == 404) {
      return true;
    }

    final type = error.type?.toLowerCase() ?? '';
    if (type == 'not found') {
      return true;
    }

    final message = error.message.toLowerCase();
    return message.contains('no account found') ||
        message.contains('account not found');
  }

  void _onOtpCodeChanged(LoginOtpCodeChanged event, Emitter<LoginState> emit) {
    // Keep the previous OTP error visible while the input is being cleared
    // (e.g. after a server rejection) and only clear it once the user starts
    // typing a new digit, so the message stays on screen until they retry.
    emit(
      state.copyWith(
        otpCode: event.code,
        errorMessage: event.code.isNotEmpty ? null : state.errorMessage,
      ),
    );
  }

  Future<void> _onOtpVerified(
    LoginOtpVerified event,
    Emitter<LoginState> emit,
  ) async {
    final email = state.email.trim();
    final otp = event.code.trim();

    if (otp.length != 6) {
      emit(state.copyWith(errorMessage: 'Please enter the 6-digit OTP'));
      return;
    }

    emit(
      state.copyWith(
        otpCode: otp,
        isOtpVerificationLoading: true,
        errorMessage: null,
      ),
    );

    // 1. Ensure the server public key is available — it is needed to encrypt
    //    the request payload. This is a no-op when already cached.
    final serverKeyResult = await _serverPublicKeyManager.ensurePublicKey();
    if (serverKeyResult is! ApiSuccess<ServerPublicKeyEntity>) {
      emit(
        state.copyWith(
          isOtpVerificationLoading: false,
          errorMessage: 'Failed to load server public key. Please try again.',
        ),
      );
      return;
    }

    // 2. Ensure the client keypair is available. The server needs the public
    //    part to encrypt the response, and we need the private part to
    //    decrypt it. This is a no-op when already generated.
    ClientKeyPairEntity? keyPair;
    try {
      keyPair = await _clientKeyPairManager.ensureKeyPair();
    } catch (_) {
      emit(
        state.copyWith(
          isOtpVerificationLoading: false,
          errorMessage: 'Failed to prepare secure session. Please try again.',
        ),
      );
      return;
    }

    // 3. JWE-encrypt the `{email, otp}` payload with the server's RSA public
    //    key (RSA-OAEP-256 / A256GCM).
    final serverPublicKey = serverKeyResult.data;
    final payload = jsonEncode({'email': email, 'otp': otp});

    String encryptedPayload;
    try {
      encryptedPayload = await _jweEncryptionService.encrypt(
        payload: payload,
        serverPublicKeyJwk: {
          'kty': serverPublicKey.kty,
          'n': serverPublicKey.n,
          'e': serverPublicKey.e,
          'alg': serverPublicKey.alg,
        },
      );
    } catch (e) {
      // ignore: avoid_print
      print('─── ENCRYPTION ERROR ──────────────────────────────');
      // ignore: avoid_print
      print('Failed to encrypt verify-login-otp payload: $e');
      // ignore: avoid_print
      print('───────────────────────────────────────────────────');
      emit(
        state.copyWith(
          isOtpVerificationLoading: false,
          errorMessage: 'Failed to encrypt credentials. Please try again.',
        ),
      );
      return;
    }

    // 4. Use the same keypair instance for both the public key sent to the
    //    server and the private key used to decrypt the response. This
    //    guarantees the server encrypted the response with the exact public
    //    key we can decrypt with.
    final clientPublicKey = keyPair.publicJwk;
    final clientPrivateKeyJwk = keyPair.fullJwk;

    // 5. Call verify-login-otp with the encrypted payload, the client public
    //    key (for the server to encrypt its response), and the client private
    //    key (for the repository to decrypt the response).
    final result = await _verifyLoginOtpUseCase(
      encryptedPayload: encryptedPayload,
      clientPublicKey: clientPublicKey,
      clientPrivateKeyJwk: clientPrivateKeyJwk,
    );

    switch (result) {
      case ApiSuccess(:final data):
        // Persist tokens, the e2e key and the user profile to secure storage.
        // Use the backend-provided `expiresAt` when available; otherwise
        // AuthTokenStorage falls back to its 15-minute default.
        await _tokenStorage.saveTokens(
          accessToken: data.accessToken,
          refreshToken: data.refreshToken,
          expiresAt: data.expiresAt,
        );
        if (data.e2eKey != null) {
          await _tokenStorage.saveE2eKey(data.e2eKey!);
        }
        await _userStorage.saveUser(data.user);

        // NOTE: The client keypair is intentionally kept in secure storage
        // after login. It is needed by TokenRefreshInterceptor to call
        // POST /auth/refresh when the access token expires. The keypair is
        // cleared on explicit logout (see AuthSessionManager.logout).

        emit(
          state.copyWith(
            isOtpVerificationLoading: false,
            isOtpVerified: true,
            isSuccess: true,
            errorMessage: null,
            successMessage: 'Welcome, ${data.user.fullName}',
          ),
        );
      case ApiFailureResult(:final error):
        // The keypair remains in secure storage, so it can be reused on the
        // next attempt. Keep it in memory as well in case the user retries
        // immediately without leaving the screen.
        emit(
          state.copyWith(
            isOtpVerificationLoading: false,
            isOtpVerified: false,
            isSuccess: false,
            errorMessage: _friendlyOtpError(error),
            successMessage: null,
          ),
        );
    }
  }

  /// Maps a verify-OTP failure to a user-friendly message.
  ///
  /// The backend returns HTTP 400 with `error.message = "Invalid email or
  /// OTP."`
  String _friendlyOtpError(ApiFailure error) {
    final isInvalidOtp =
        error.statusCode == 400 ||
        error.message.toLowerCase().contains('invalid email or otp');

    return isInvalidOtp ? AppStrings.invalidOtpMessage : error.message;
  }

  void _onOtpDialogDismissed(
    LoginOtpDialogDismissed event,
    Emitter<LoginState> emit,
  ) {
    emit(state.copyWith(showOtpDialog: false));
  }

  void _onAccountNotFoundDialogDismissed(
    LoginAccountNotFoundDialogDismissed event,
    Emitter<LoginState> emit,
  ) {
    emit(state.copyWith(showAccountNotFoundDialog: false));
  }
}
