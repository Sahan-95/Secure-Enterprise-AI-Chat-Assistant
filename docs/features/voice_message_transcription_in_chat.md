# Feature: Voice Message Transcription in AI Assistant Chat

## Overview

This feature extends the existing voice recording flow in the `ChatInputBar`
so that when the user taps **send** on a recorded clip, the recorded audio is
transcribed to text and shown as a normal user text message in the AI
assistant chat screen. The user sees the transcribed text under the user
avatar — the audio file itself is not rendered in the chat list.

> **Scope:** This is a UI-only implementation. The `speech_to_text` package
> performs **live on-device recognition** while the microphone is recording
> — it does **not** transcribe an audio file from disk. The recognized words
> are accumulated during recording, finalized when the user taps **stop**,
> and emitted as a normal user text message when the user taps **send**. No
> backend transcription, upload, or storage is involved; the recorded audio
> file is discarded after the message is sent.

## User Flow

1. User taps the **mic** button → `ChatInputBar` switches to the
   **recording** layout (`✕ | timer | wave | stop`). At the same time the
   `VoiceRecordingBloc` starts the `SpeechToTextService` listener so that
   recognition runs in parallel with the audio recording. The native speech
   recognition permission prompt is shown the first time.
2. User taps **stop** → the bar switches to the **recorded** layout
   (`✕ | file info | send`). The `SpeechToTextService` listener is stopped
   and the accumulated recognized words become the finalized
   `transcribedText` on `VoiceRecordingState`.
3. User taps **send**:
   - The `VoiceRecordingBloc` resets to `idle` and exposes the finalized
     `transcribedText`.
   - The `AiAssistantScreen` listens for the finalized text and dispatches
     `AiAssistantMessageSent(transcribedText)`, so the text appears as a
     normal user message bubble under the user avatar.
   - If the recognizer produced no words (or speech recognition was
     unavailable), a snackbar explains the failure and no message is added.

## Packages

| Package | Purpose | Status |
| --- | --- | --- |
| `speech_to_text: ^7.4.0` | On-device speech recognition (iOS / Android) | **Add** to `pubspec.yaml` |
| `record: ^6.0.2` | Audio recording (already used) | Already present |
| `path_provider: ^2.1.5` | Temp file path (already used) | Already present |
| `permission_handler: ^13.0.2` | Mic permission (already used) | Already present |

### Why `speech_to_text` 7.4.0?

- Cross-platform on-device recognition (SFSpeechRecognizer on iOS,
  Android's `SpeechRecognizer` on Android).
- Exposes `initialize()`, `listen(onResult:)` and `stop()`; we call
  `listen` with `ListenMode.dictation` for longer spoken content and
  `partialResults: true` so the recognized words accumulate while the user
  is still talking.
- Already handles the platform speech permission dialog separately from the
  microphone permission — we call `initialize()` before listening, which
  triggers the native "speech recognition" permission prompt the first time.
- **Note:** `speech_to_text` cannot transcribe an existing audio file — it
  only recognizes live microphone input. That is why recognition is started
  alongside the recording rather than after the send button is tapped.

## Platform Configuration

### Android — `android/app/src/main/AndroidManifest.xml`

`speech_to_text` requires the following permissions (in addition to the
already-declared `RECORD_AUDIO`):

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission
    android:name="android.permission.BLUETOOTH_ADMIN" />
<uses-permission
    android:name="android.permission.BLUETOOTH_CONNECT" />
```

> `RECORD_AUDIO` is already declared in the manifest for the existing voice
> recording feature. `speech_to_text` adds the BLUETOOTH entries so it can
> route audio through connected headsets; they are no-ops when Bluetooth is
> not present.

### iOS — `ios/Runner/Info.plist`

`speech_to_text` requires two privacy usage descriptions (in addition to the
already-declared `NSMicrophoneUsageDescription`):

```xml
<key>NSMicrophoneUsageDescription</key>
<string>We need microphone access to record voice messages for the AI assistant.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>We use speech recognition to transcribe your voice messages into text.</string>
```

> `NSMicrophoneUsageDescription` is already present. We only add the speech
> recognition description.

## Clean Architecture Layers

### 1. Service — `lib/core/services/speech_to_text_service.dart`

A thin, testable wrapper around `speech_to_text`'s `SpeechToText`. Because
the plugin only recognizes live microphone input, the service exposes a
**start / stop** style API that the BLoC drives in parallel with the
`VoiceRecordingService`:

- `Future<bool> initialize()` — calls `SpeechToText.initialize()` which
  triggers the native speech permission prompt on first use; returns
  `true` if the recognizer is ready. Idempotent — safe to call multiple times.
- `Future<bool> startListening({ValueChanged<String>? onPartialResult})` —
  calls `SpeechToText.listen` with `ListenMode.dictation` and
  `partialResults: true`. Each recognized phrase is appended to an
  internal buffer; `onPartialResult` is invoked with the accumulated text
  so the BLoC can surface live partial results on the state if desired.
- `Future<String> stopListening()` — stops the listener and returns the
  finalized accumulated text (trimmed). Safe to call when not listening
  (returns an empty string).
- `void cancel()` — cancels any in-progress listening session and clears the
  buffer.
- `void dispose()` — releases the recognizer.

The service never throws; recognition failures are surfaced via
`hasError`/`lastError` on the wrapped `SpeechToText`, which the BLoC checks
after `stopListening()` to decide whether to show an error snackbar.

### 2. BLoC — `lib/presentation/blocs/voice_recording/voice_recording_bloc.dart`

The existing `VoiceRecordingBloc` is extended (not replaced) with a new
field `transcribedText` on `VoiceRecordingState`. Recognition runs in
parallel with the audio recording:

- `VoiceRecordingStarted` — after `VoiceRecordingService.startRecording()`
  succeeds, the handler also calls `SpeechToTextService.initialize()` and
  `SpeechToTextService.startListening(onPartialResult: ...)`. The partial
  result callback dispatches an internal `VoiceRecognitionPartial` event
  (same pattern as `VoiceRecordingTick`) so the BLoC can safely update
  `state.transcribedText` without using a stale `Emitter`.
- `VoiceRecordingStopped` — after `VoiceRecordingService.stopRecording()`
  returns the file path, the handler calls
  `SpeechToTextService.stopListening()` to finalize the accumulated text and
  stores it as `state.transcribedText`. The state transitions to `recorded`
  with both `filePath` and `transcribedText` set.
- `VoiceRecordingSent` — resets to `idle`; the parent screen reads
  `state.transcribedText` (via a `BlocListener`) **before** dispatching this
  event and forwards the text to the `AiAssistantBloc` as a regular
  `AiAssistantMessageSent`.
- `VoiceRecordingCancelled` — also calls `SpeechToTextService.cancel()` to
  tear down the recognizer and clears `transcribedText`.

- **New state field:** `transcribedText` (`String?`) — the accumulated
  recognized text, cleared on every new recording cycle and set when the
  listener is stopped.

### 3. Widget — `lib/presentation/widgets/chat/chat_input_bar.dart`

No new visual state is needed — the `recorded` layout already shows the
file info and a send button, and the `idle` layout returns after `send`.
The transcribed text itself is not shown in the input bar; it appears as a
normal user message bubble once the parent screen forwards it to the
`AiAssistantBloc`.

### 4. Screen — `lib/presentation/screens/ai_assistant/ai_assistant_screen.dart`

The `onSendVoice` callback is updated:

- It reads the finalized `transcribedText` from the current
  `VoiceRecordingState` and, if non-empty, dispatches
  `AiAssistantMessageSent(transcribedText)` so the text appears as a normal
  user message bubble. If the text is empty it shows a snackbar instead.
- It then dispatches `VoiceRecordingSent(filePath)` so the BLoC resets to
  `idle`.
- `_scrollToBottom()` is called after the message is dispatched.

### 5. Service locator — `lib/core/managers/service_locator.dart`

Register `SpeechToTextService` as a lazy singleton and inject it into the
`VoiceRecordingBloc` factory:

```dart
getIt.registerLazySingleton<SpeechToTextService>(() => SpeechToTextService());
getIt.registerFactory<VoiceRecordingBloc>(
  () => VoiceRecordingBloc(
    voiceRecordingService: getIt<VoiceRecordingService>(),
    speechToTextService: getIt<SpeechToTextService>(),
  ),
);
```

> `VoiceRecordingService` is also lifted to a lazy singleton so it can be
> injected (it was previously created inline by the BLoC).

## UI Details

The recorded layout is unchanged from the existing voice recording feature:
the user sees `✕ | file info | send` and taps **send** to emit the
transcribed text as a normal user message bubble. No new visual state is
required.

## Error Handling

| Failure | UX |
| --- | --- |
| Speech recognition not available on device | Snackbar: "Speech recognition is not available on this device." |
| Speech permission denied | Snackbar: "Speech recognition permission was denied. Enable it in Settings to transcribe voice messages." |
| Recognition returns empty text | Snackbar: "Could not transcribe the recording. Please try speaking more clearly." |
| `startListening` / `stopListening` throws | Snackbar: "Transcription failed. Please try again." |

In every failure case the BLoC still returns to `idle`/`recorded` and the
user can retry; no empty message is added to the chat list.

## Implementation TODOs

- [x] Add `speech_to_text: ^7.4.0` to `pubspec.yaml` and run `flutter pub get`.
- [x] Add `BLUETOOTH` / `BLUETOOTH_ADMIN` / `BLUETOOTH_CONNECT` permissions to
      `android/app/src/main/AndroidManifest.xml`.
- [x] Add `NSSpeechRecognitionUsageDescription` to `ios/Runner/Info.plist`.
- [ ] Create `lib/core/services/speech_to_text_service.dart`.
- [ ] Lift `VoiceRecordingService` to a lazy singleton in
      `service_locator.dart` and inject it into `VoiceRecordingBloc`.
- [ ] Register `SpeechToTextService` in `service_locator.dart` and inject
      it into `VoiceRecordingBloc`.
- [ ] Add `transcribedText` field to `VoiceRecordingState` and its
      `copyWith`.
- [ ] Add a `VoiceRecognitionPartial` internal event to
      `voice_recording_event.dart`.
- [ ] Update `VoiceRecordingStarted` to also start speech recognition.
- [ ] Update `VoiceRecordingStopped` to finalize the transcribed text.
- [ ] Update `VoiceRecordingCancelled` to cancel speech recognition.
- [ ] Update `ai_assistant_screen.dart` `onSendVoice` to read
      `transcribedText` and dispatch `AiAssistantMessageSent`.
- [ ] Add speech-to-text strings to `app_strings.dart`.
- [ ] Run `flutter pub get` and verify the app builds.

## Implementation TODOs

- [x] Add `speech_to_text: ^7.4.0` to `pubspec.yaml` and run `flutter pub get`.
- [x] Add `BLUETOOTH` / `BLUETOOTH_ADMIN` / `BLUETOOTH_CONNECT` permissions to
      `android/app/src/main/AndroidManifest.xml`.
- [x] Add `NSSpeechRecognitionUsageDescription` to `ios/Runner/Info.plist`.
- [ ] Create `lib/core/services/speech_to_text_service.dart`.
- [ ] Lift `VoiceRecordingService` to a lazy singleton in
      `service_locator.dart` and inject it into `VoiceRecordingBloc`.
- [ ] Register `SpeechToTextService` in `service_locator.dart` and inject
      it into `VoiceRecordingBloc`.
- [ ] Add `transcribedText` field to `VoiceRecordingState` and its
      `copyWith`.
- [ ] Add a `VoiceRecognitionPartial` internal event to
      `voice_recording_event.dart`.
- [ ] Update `VoiceRecordingStarted` to also start speech recognition.
- [ ] Update `VoiceRecordingStopped` to finalize the transcribed text.
- [ ] Update `VoiceRecordingCancelled` to cancel speech recognition.
- [ ] Update `chat_input_bar.dart` recorded layout to render the file info
      and send button (no new visual state needed).
- [ ] Update `ai_assistant_screen.dart` `onSendVoice` to read
      `transcribedText` and dispatch `AiAssistantMessageSent`.
- [ ] Add speech-to-text strings to `app_strings.dart`.
- [ ] Run `flutter pub get` and verify the app builds.
