# Secure Enterprise AI Chat Assistant

A cross-platform **Flutter** mobile application for the IAMISMO platform — a secure, end-to-end-encrypted corporate AI chatbot assistant. The app lets users authenticate via phone OTP, browse available AI assistants, and chat in real time over a WebSocket channel with on-device voice recording, speech-to-text transcription, and token-quota tracking.

Built with **Clean Architecture** and **BLoC** state management for a maintainable, testable, and scalable codebase.

---

## Table of Contents

- [Key Features](#key-features)
- [Technology Stack](#technology-stack)
- [Architecture](#architecture)
- [State Management](#state-management)
- [Project Structure](#project-structure)
- [Security & Encryption](#security--encryption)
- [API Integration](#api-integration)
- [Routing](#routing)
- [Dependency Injection](#dependency-injection)
- [Getting Started](#getting-started)
- [Configuration](#configuration)
- [Build & Code Generation](#build--code-generation)
- [Testing](#testing)
- [Platform Support](#platform-support)
- [Documentation](#documentation)

---

## Key Features

| Feature | Description |
|---------|-------------|
| **OTP Authentication** | Phone-number login with one-time password verification. |
| **End-to-End Encryption** | Login payloads encrypted via RSA-OAEP-256 + A256GCM JWE; post-login responses decrypted with a symmetric e2e key. |
| **Real-Time Chat** | WebSocket-based live messaging with automatic re-authentication after token refresh. |
| **AI Assistant Browsing** | Browse and select from a list of corporate AI chatbots per service. |
| **Voice Messages** | Record voice messages from the chat input bar using the device microphone. |
| **Speech-to-Text Transcription** | On-device speech recognition converts voice messages to text before sending. |
| **Token Quota Tracking** | Tracks max / used / remaining tokens per chatbot and shows a banner when the limit is exceeded. |
| **Rich Link Detection** | Detects URLs in chat messages and renders them as tappable rich links with image previews. |
| **Session History Drawer** | Side drawer showing recent chatbot sessions for quick re-entry. |
| **Secure Storage** | All sensitive data (tokens, keys, user profile) stored in platform-encrypted secure storage. |
| **Fresh-Install Detection** | Wipes stale secure-storage data on a fresh install so the login flow starts clean. |
| **Auto Token Refresh** | Proactive (pre-expiry) and reactive (401) access-token refresh with e2e key rotation. |

---

## Technology Stack

| Category | Technology |
|----------|-----------|
| **Framework** | Flutter (Dart SDK ≥ 3.10.0) |
| **State Management** | `flutter_bloc` + `equatable` |
| **Dependency Injection** | `get_it` (service locator) |
| **Routing** | `go_router` |
| **HTTP / API Client** | `dio` + `retrofit` (code-generated) |
| **Real-Time Communication** | `web_socket_channel` |
| **Security / Cryptography** | `jose` (JWE/JWS), `cryptography` |
| **Secure Storage** | `flutter_secure_storage` (keychain / keystore) |
| **Local Storage** | `shared_preferences` (non-sensitive flags) |
| **Voice Recording** | `record` |
| **Speech Recognition** | `speech_to_text` |
| **Localization** | `intl` |
| **SVG / Assets** | `flutter_svg` |
| **Route Animations** | `animations` |
| **URL Launcher** | `url_launcher` |
| **Permissions** | `permission_handler` |
| **Code Generation** | `build_runner`, `json_serializable`, `retrofit_generator` |
| **Linting** | `flutter_lints` |
| **Functional Programming** | `dartz` (Either / Failure handling) |

---

## Architecture

The app follows **Clean Architecture** principles with three distinct layers and a shared `core/` layer:

```mermaid
flowchart TD
    UI["Presentation Layer<br/>(Screens · Widgets · BLoCs)"] --> Domain["Domain Layer<br/>(Entities · Use Cases · Repository Contracts)"]
    Domain --> Data["Data Layer<br/>(Repositories Impl · Data Sources · Retrofit Services · Models)"]
    Data --> Core["Core Layer<br/>(Network · Security · Storage · Services · Theme · Utils)"]
    style UI fill:#e3f2fd,stroke:#1976d2
    style Domain fill:#e8f5e9,stroke:#388e3c
    style Data fill:#fff3e0,stroke:#f57c00
    style Core fill:#f3e5f5,stroke:#7b1fa2
```

### Layer Responsibilities

**`presentation/`** — UI layer containing Flutter widgets, screens, and BLoCs. Interacts with the domain layer exclusively through use cases and entities. No direct network or storage access.

**`domain/`** — Pure Dart business logic layer defining:
- `entities/` — Plain data classes (`AuthUser`, `ChatMessage`, `ChatbotSession`, `TokenStatus`, etc.)
- `repositories/` — Abstract repository contracts (`AuthRepository`, `ChatbotRepository`)
- `use_cases/` — Single-purpose operations (`RequestLoginOtpUseCase`, `VerifyLoginOtpUseCase`, `GetChatbotSessionsUseCase`, …). Use cases orchestrate business rules and are the gateway between presentation and data layers.

**`data/`** — Implementation of the domain layer's repository contracts:
- `data_sources/` — Remote data sources wrapping Retrofit services
- `models/` — Request/response DTOs with JSON serialization (code-generated)
- `repositories/` — Repository implementations coordinating data sources with encryption services
- `services/` — Retrofit-generated HTTP clients for auth and chatbot APIs

**`core/`** — Cross-cutting infrastructure shared by all layers:

```text
core/
├── managers/         Session & key-pair orchestrators
├── network/          Dio client, interceptors, WebSocket client, exceptions
├── security/         JWE encryption, e2e decryption
├── services/         Speech-to-text, voice recording
├── storage/          Secure-storage classes (tokens, keys, user, chatbot cache)
├── theme/            App ThemeData (light/dark)
└── utils/           Constants, enums, extensions, helpers, route config
```

### Request Flow Example (Login)

```mermaid
sequenceDiagram
    participant UI as LoginScreen
    participant Bloc as LoginBloc
    participant UC as VerifyLoginOtpUseCase
    participant Repo as AuthRepositoryImpl
    datasource DataSource as AuthRemoteDataSource
    participant JWE as JweEncryptionService
    participant API as AuthService (Retrofit)
    UI->>Bloc: VerifyOtpPressed(phone, otp)
    Bloc->>UC: call(phone, otp)
    UC->>Repo: verifyLoginOtp(request)
    Repo->>JWE: encrypt(verify-request)
    JWE->>Repo: encrypted JWE compact
    Repo->>DataSource: send encrypted payload
    DataSource->>API: POST /auth/verify-login-otp
    API-->>DataSource: encrypted response
    DataSource->>Repo: encrypted response
    Repo->>JWE: decrypt(response)
    JWE-->>Repo: tokens + e2e key
    Repo-->>UC: AuthUser entity
    UC-->>Bloc: Either<Failure, AuthUser>
    Bloc-->>UI: LoginSuccess / LoginFailed
```

---

## State Management

The app uses **BLoC (Business Logic Component)** pattern via `flutter_bloc`.

| BLoC | Responsibility |
|------|---------------|
| `LoginBloc` | OTP request → OTP verify → persist tokens/user + generate client RSA keypair |
| `ChatListBloc` | Load chatbots for a selected service |
| `AiAssistantBloc` | WebSocket send/receive, response decryption, token-limit handling, session loading |
| `RecentChatsBloc` | Load cached session history from `ChatbotStorage` for the side drawer |
| `VoiceRecordingBloc` | Microphone capture state + speech-to-text transcription |

**Patterns used:**
- Each BLoC follows the standard trio: `*_bloc.dart` + `*_event.dart` + `*_state.dart`.
- Events are dispatched from the presentation layer; BLoCs delegate to use cases and emit states.
- `Equatable` enables value equality so BLoC state changes are correctly detected.
- `dartz`'s `Either<Failure, Success>` propagates errors from data → domain → presentation without exceptions.
- BLoCs are registered as **factories** in `get_it` (fresh instance per screen); storage, services, and use cases are lazy singletons.

---

## Project Structure

```
lib/
├── main.dart                          # App entry — DI setup, fresh-install cleanup, runApp
├── core/
│   ├── managers/                      # AuthSession / KeyPair / ServerPublicKey managers
│   ├── network/
│   │   ├── dio_client.dart            # Dio factory with interceptor chain
│   │   ├── api_result.dart            # Generic ApiResult<Success|Failure>
│   │   ├── interceptors/
│   │   │   ├── auth_interceptor.dart            # Bearer token + proactive refresh
│   │   │   ├── token_refresh_interceptor.dart    # Reactive 401 → refresh flow
│   │   │   ├── response_decryption_interceptor.dart  # e2e decrypt
│   │   │   ├── logging_interceptor.dart         # Decrypted request/response logging
│   │   │   └── error_interceptor.dart           # Dio → AppException mapping
│   │   ├── services/token_refresh_service.dart  # /auth/refresh + e2e rotation
│   │   └── websocket/chat_web_socket_client.dart
│   ├── security/
│   │   ├── jwe_encryption_service.dart  # RSA-OAEP-256 + A256GCM JWE
│   │   └── e2e_decryption_service.dart  # Direct-mode symmetric e2e
│   ├── services/
│   │   ├── speech_to_text_service.dart
│   │   └── voice_recording_service.dart
│   ├── storage/                       # 6 secure-storage + 1 SharedPreferences classes
│   ├── theme/app_theme.dart
│   └── utils/
│       ├── constants/                 # api_urls, assets, colors, strings, text_styles
│       ├── enums/                     # bot_type, device_scale_type, service_status
│       ├── extensions/                # context, service_status, widget
│       ├── helpers/                   # link_detector, responsive_helper
│       └── routes/                    # app_router, app_routes
├── data/
│   ├── data_sources/                  # Auth + Chatbot remote data sources
│   ├── models/                        # Serialized DTOs (auth, chatbot, base)
│   ├── repositories/                  # Repository implementations
│   └── services/                      # Retrofit clients (auth_service, chatbot_service)
├── domain/
│   ├── entities/                      # 9 domain entities
│   ├── repositories/                  # Abstract contracts
│   └── use_cases/                     # 8 use cases
└── presentation/
    ├── blocs/                         # login, chat_list, ai_assistant, recent_chats, voice_recording
    ├── screens/                      # splash, login, services, chat_list, ai_assistant
    └── widgets/                      # app_bars, buttons, cards, chat, dialogs, indicators, inputs, navigation
```

---

## Security & Encryption

The app implements two complementary JWE-based encryption mechanisms:

### 1. Login Flow — Asymmetric JWE (`JweEncryptionService`)

| Aspect | Value |
|--------|-------|
| Key wrapping | `RSA-OAEP-256` |
| Content encryption | `A256GCM` |
| Server key | Fetched from `/auth/public-key` and cached |
| Client keypair | Generated on-device, full private JWK stored in secure storage |

The client encrypts login/OTP payloads to the server's RSA public key. The server returns tokens + a 32-byte **e2e key** inside a JWE encrypted back to the client's RSA public key — only the client's private key can decrypt it.

### 2. Post-Login — Symmetric E2E (`E2eDecryptionService`)

| Aspect | Value |
|--------|-------|
| Algorithm | `dir` (direct CEK) |
| Content encryption | `A256GCM` |
| CEK | 32-byte e2e key (ASCII) |

All API responses after login carry an `encrypted_payload` field. The `ResponseDecryptionInterceptor` decrypts these in-flight using the e2e key. Per-field strings (e.g., `first_message_preview`) use `decryptString`.

### Token Lifecycle

1. Login → access + refresh tokens, e2e key, and token `expires_at` stored in secure storage.
2. **Proactive refresh** — `AuthInterceptor` refreshes before expiry passes.
3. **Reactive refresh** — `TokenRefreshInterceptor` catches 401s, calls `/auth/refresh`, rotates the e2e key, and notifies `TokenRefreshNotifier` (so the WebSocket reconnects with the new token).
4. **Fresh-install wipe** — On a new install, `AppInstallationStorage` detects it via `SharedPreferences` and clears all secure-storage keys.

---

## API Integration

Network calls use **Dio** + **Retrofit** (code-generated via `retrofit_generator`). A custom interceptor chain manages authentication, decryption, logging, and error mapping.

### Endpoints

**Auth Service**

| Method | Path | Purpose |
|--------|------|---------|
| POST | `/auth/request-login-otp` | Request OTP to phone number |
| POST | `/auth/verify-login-otp` | Verify OTP (JWE-encrypted) → tokens + e2e key |
| GET | `/auth/public-key` | Fetch server RSA public key |
| POST | `/auth/refresh` | Refresh access token |

**Chatbot Service**

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/chatbots/` | List chatbots |
| GET | `/chatbots/{chatbot_id}/sessions` | List sessions for a chatbot |
| GET | `/chatbots/{chatbot_id}/sessions/{session_id}/messages` | Session message history |
| GET | `/chatbots/{chatbot_id}/token-status` | Token quota status |

**WebSocket**

| Path | Purpose |
|------|---------|
| `/ws/chat` | Real-time chat | All timeouts (connect / receive / send) are 30 s.

---

## Routing

Navigation uses **GoRouter** (`go_router`) with declarative, path-based routes:

| Route | Screen | Params |
|-------|--------|--------|
| `/` | `SplashScreen` | — |
| `/login` | `LoginScreen` | — |
| `/services` | `ServicesScreen` | — *(currently commented out)* |
| `/chat-list/:serviceId` | `ChatListScreen` | `:serviceId` |
| `/ai-assistant` | `AiAssistantScreen` | query: `botId`, `botName`, `serviceId`, `welcomeMessage` |

---

## Dependency Injection

`get_it` provides a service-locator container registered in `service_locator.dart`:

- **Lazy singletons** — Storage, Retrofit services, encryption services, use cases (stateless).
- **Factories** — BLoCs (fresh instance per screen).

`AuthSessionManager` orchestrates auth state across multiple storage classes and is accessible globally via `getIt`.

---

## Getting Started

### Prerequisites

- Flutter SDK ≥ 3.10.0 (Dart ≥ 3.10)
- Android Studio / Xcode (for platform builds)
- A running backend (Auth on port 8000, Chatbot on port 8001) or a QA endpoint

### Install

```bash
flutter pub get
```

### Run code generation (Retrofit + JSON serializable mappers)

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Run the app

```bash
flutter run
```

---

## Configuration

API base URLs are defined in `lib/core/utils/constants/api_constants.dart`:

```dart
static const String baseUrl = 'http://localhost:8000';           // Auth
static const String chatbotsBaseUrl = 'http://localhost:8001';    // Chatbot
```

QA endpoints are available as commented-out alternatives in the same file. Adjust the base URLs to point at your environment before running.

---

## Build & Code Generation

Generated files use `.g.dart` suffix and are produced by:

- `retrofit_generator` — HTTP client implementations (`auth_service.g.dart`, `chatbot_service.g.dart`)
- `json_serializable` — `fromJson` / `toJson` for all model DTOs

Re-run the generator whenever you change annotations on models or service interfaces:

```bash
dart run build_runner build --delete-conflicting-outputs

# Watch mode for active development:
dart run build_runner watch --delete-conflicting-outputs
```

---

## Testing

```bash
flutter test
```

Widget tests live in `test/widget_test.dart`. The domain layer (use cases, entities) is pure Dart and easily unit-testable; the repository contracts make mocking the data layer straightforward.

---

## Platform Support

| Platform | Status |
|----------|--------|
| Android | ✅ Configured |
| iOS | ✅ Configured (CocoaPods) |
| macOS | ✅ Configured |
| Linux | ✅ Scaffolded |
| Windows | ✅ Scaffolded |
| Web | ✅ Scaffolded |

---

## Documentation

In-depth design notes for implemented features live in [`docs/features/`](docs/features/):

| Document | Topic |
|----------|-------|
| `token_refresh_implementation.md` | Proactive + reactive token refresh with e2e rotation |
| `fix_premature_token_refresh.md` | Fix for premature refresh race condition |
| `fix_websocket_decryption_after_token_refresh.md` | WebSocket re-auth after refresh |
| `handle_token_limit_exceeded.md` | Token-quota limit handling |
| `persist_token_limit_state.md` | Persisting token-limit state |
| `voice_recording_in_chat_input_bar.md` | Voice recording UX |
| `voice_message_transcription_in_chat.md` | Speech-to-text transcription |
| `rich_link_detection_and_image_preview.md` | URL detection + image previews |
| `scroll_to_bottom_on_recent_chat.md` | Auto-scroll behavior |
| `load_historical_chat_messages.md` | Loading session history |
| `chatbot_session_history_in_drawer.md` | Session history drawer |
| `fix_corporate_chatbot_resolution.md` | Corporate chatbot resolution fix |
| `retry_token_status_api.md` | Token-status retry logic |
| `fix_stale_e2e_key_after_token_refresh.md` | Stale e2e key fix |

---

## License

Proprietary — All rights reserved.
