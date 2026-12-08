import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/data_sources/auth_remote_data_source.dart';
import '../../data/data_sources/chatbot_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/chatbot_repository_impl.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/chatbot_service.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/chatbot_repository.dart';
import '../../domain/use_cases/get_chatbot_session_messages_use_case.dart';
import '../../domain/use_cases/get_chatbot_sessions_use_case.dart';
import '../../domain/use_cases/get_chatbots_use_case.dart';
import '../../domain/use_cases/get_chatbot_token_status_use_case.dart';
import '../../domain/use_cases/get_corporate_chatbot_use_case.dart';
import '../../domain/use_cases/get_server_public_key_use_case.dart';
import '../../domain/use_cases/request_login_otp_use_case.dart';
import '../../domain/use_cases/verify_login_otp_use_case.dart';
import '../../presentation/blocs/ai_assistant/ai_assistant_bloc.dart';
import '../../presentation/blocs/chat_list/chat_list_bloc.dart';
import '../../presentation/blocs/login/login_bloc.dart';
import '../../presentation/blocs/recent_chats/recent_chats_bloc.dart';
import '../../presentation/blocs/voice_recording/voice_recording_bloc.dart';
import '../network/dio_client.dart';
import '../network/services/token_refresh_service.dart';
import '../security/e2e_decryption_service.dart';
import '../security/jwe_encryption_service.dart';
import '../services/speech_to_text_service.dart';
import '../services/voice_recording_service.dart';
import '../storage/app_installation_storage.dart';
import '../storage/auth_token_storage.dart';
import '../storage/auth_user_storage.dart';
import '../storage/chatbot_storage.dart';
import '../storage/client_key_pair_storage.dart';
import '../storage/server_public_key_storage.dart';
import '../utils/constants/api_constants.dart';
import 'auth_session_manager.dart';
import 'client_key_pair_manager.dart';
import 'server_public_key_manager.dart';

/// Global service locator for dependency injection.
final GetIt getIt = GetIt.instance;

/// Registers all app dependencies.

Future<void> setupLocator() async {
  // Core
  final sharedPrefs = await SharedPreferences.getInstance();
  getIt.registerLazySingleton<SharedPreferences>(() => sharedPrefs);

  getIt.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  getIt.registerLazySingleton<AuthTokenStorage>(
    () => AuthTokenStorage(getIt<FlutterSecureStorage>()),
  );
  getIt.registerLazySingleton<AuthUserStorage>(
    () => AuthUserStorage(getIt<FlutterSecureStorage>()),
  );
  getIt.registerLazySingleton<ServerPublicKeyStorage>(
    () => ServerPublicKeyStorage(getIt<FlutterSecureStorage>()),
  );
  getIt.registerLazySingleton<ClientKeyPairStorage>(
    () => ClientKeyPairStorage(getIt<FlutterSecureStorage>()),
  );
  getIt.registerLazySingleton<ChatbotStorage>(
    () => ChatbotStorage(getIt<FlutterSecureStorage>()),
  );
  getIt.registerLazySingleton<AppInstallationStorage>(
    () => AppInstallationStorage(getIt<SharedPreferences>()),
  );
  getIt.registerLazySingleton<AuthSessionManager>(
    () => AuthSessionManager(
      getIt<AuthTokenStorage>(),
      getIt<ClientKeyPairStorage>(),
    ),
  );
  getIt.registerLazySingleton<E2eDecryptionService>(
    () => const E2eDecryptionService(),
  );
  getIt.registerLazySingleton<JweEncryptionService>(
    () => const JweEncryptionService(),
  );
  getIt.registerLazySingleton<TokenRefreshNotifier>(
    () => TokenRefreshNotifier(),
  );

  // Voice recording & speech-to-text services. Registered as lazy singletons
  // so they can be injected into [VoiceRecordingBloc] and reused across
  // chat sessions. Each [VoiceRecordingBloc] instance still owns the
  // lifecycle (dispose) of the services it borrows.
  getIt.registerLazySingleton<VoiceRecordingService>(
    () => VoiceRecordingService(),
  );
  getIt.registerLazySingleton<SpeechToTextService>(
    () => SpeechToTextService(),
  );
  getIt.registerLazySingleton<Dio>(
    () => createDioClient(
      getIt<AuthTokenStorage>(),
      getIt<E2eDecryptionService>(),
      getIt<ClientKeyPairStorage>(),
      getIt<JweEncryptionService>(),
      getIt<TokenRefreshNotifier>(),
    ),
  );

  // Services
  // AuthService uses the default base URL configured on the shared Dio
  // instance (http://localhost:8000).
  getIt.registerLazySingleton<AuthService>(() => AuthService(getIt<Dio>()));
  // ChatbotService targets a separate backend, so its base URL is overridden
  // via the Retrofit factory's `baseUrl` parameter. The shared Dio instance
  // (with its auth/logging/error interceptors) is still reused.
  getIt.registerLazySingleton<ChatbotService>(
    () => ChatbotService(getIt<Dio>(), baseUrl: ApiConstants.chatbotsBaseUrl),
  );

  // Data sources
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(getIt<AuthService>()),
  );
  getIt.registerLazySingleton<ChatbotRemoteDataSource>(
    () => ChatbotRemoteDataSource(getIt<ChatbotService>()),
  );

  // Repositories
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      getIt<AuthRemoteDataSource>(),
      getIt<JweEncryptionService>(),
    ),
  );
  getIt.registerLazySingleton<ChatbotRepository>(
    () => ChatbotRepositoryImpl(
      getIt<ChatbotRemoteDataSource>(),
      getIt<E2eDecryptionService>(),
      getIt<AuthTokenStorage>(),
    ),
  );

  // Use cases
  getIt.registerLazySingleton<RequestLoginOtpUseCase>(
    () => RequestLoginOtpUseCase(getIt<AuthRepository>()),
  );
  getIt.registerLazySingleton<VerifyLoginOtpUseCase>(
    () => VerifyLoginOtpUseCase(getIt<AuthRepository>()),
  );
  getIt.registerLazySingleton<GetServerPublicKeyUseCase>(
    () => GetServerPublicKeyUseCase(getIt<AuthRepository>()),
  );
  getIt.registerLazySingleton<ServerPublicKeyManager>(
    () => ServerPublicKeyManager(
      getIt<GetServerPublicKeyUseCase>(),
      getIt<ServerPublicKeyStorage>(),
    ),
  );
  getIt.registerLazySingleton<ClientKeyPairManager>(
    () => ClientKeyPairManager(getIt<ClientKeyPairStorage>()),
  );
  getIt.registerLazySingleton<GetChatbotsUseCase>(
    () => GetChatbotsUseCase(getIt<ChatbotRepository>()),
  );
  getIt.registerLazySingleton<GetCorporateChatbotUseCase>(
    () => GetCorporateChatbotUseCase(getIt<ChatbotRepository>()),
  );
  getIt.registerLazySingleton<GetChatbotSessionsUseCase>(
    () => GetChatbotSessionsUseCase(
      getIt<ChatbotRepository>(),
      getIt<GetCorporateChatbotUseCase>(),
    ),
  );

  getIt.registerLazySingleton<GetChatbotSessionMessagesUseCase>(
    () => GetChatbotSessionMessagesUseCase(
      getIt<ChatbotRepository>(),
      getIt<ChatbotStorage>(),
    ),
  );

  getIt.registerLazySingleton<GetChatbotTokenStatusUseCase>(
    () => GetChatbotTokenStatusUseCase(getIt<ChatbotRepository>()),
  );

  // BLoCs
  getIt.registerFactory<LoginBloc>(
    () => LoginBloc(
      getIt<RequestLoginOtpUseCase>(),
      getIt<VerifyLoginOtpUseCase>(),
      getIt<AuthTokenStorage>(),
      getIt<AuthUserStorage>(),
      getIt<ServerPublicKeyManager>(),
      getIt<ClientKeyPairManager>(),
      getIt<JweEncryptionService>(),
    ),
  );
  getIt.registerFactory<ChatListBloc>(
    () => ChatListBloc(getIt<GetChatbotsUseCase>()),
  );
  getIt.registerFactory<AiAssistantBloc>(
    () => AiAssistantBloc(
      getIt<AuthTokenStorage>(),
      getIt<GetCorporateChatbotUseCase>(),
      getIt<E2eDecryptionService>(),
      getIt<ChatbotStorage>(),
      getIt<GetChatbotSessionMessagesUseCase>(),
      getIt<TokenRefreshNotifier>(),
      getIt<GetChatbotTokenStatusUseCase>(),
    ),
  );
  getIt.registerFactory<RecentChatsBloc>(
    () => RecentChatsBloc(
      getIt<GetChatbotSessionsUseCase>(),
      getIt<ChatbotStorage>(),
    ),
  );
  getIt.registerFactory<VoiceRecordingBloc>(
    () => VoiceRecordingBloc(
      voiceRecordingService: getIt<VoiceRecordingService>(),
      speechToTextService: getIt<SpeechToTextService>(),
    ),
  );
}
