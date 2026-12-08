# Feature: Voice Recording in AI Assistant Chat Input Bar

## Overview

Add a voice recording flow to the `ChatInputBar` on the AI assistant screen. When the user taps the **mic** button the bar transforms into a **recording** layout: the attach (`+`) button and text field are replaced by a **cancel (✕)** button, a **running timer**, and a **voice-wave animation**; the mic button becomes a **stop** button and the send button is hidden while recording. Tapping **cancel** returns the bar to its initial state. Tapping **stop** stops the recording and shows a **review** layout: the **cancel (✕)** button, the recorded file name / duration, and a **send** button on the right. Tapping **cancel** from the review state also returns the bar to its initial state.

The first time the user taps the mic, the OS-native microphone permission dialog is shown. Permission is requested through the `permission_handler` package (already a dependency). If the user denies permission, the bar stays in its initial state and a short snackbar message is shown.

## State Machine

```
┌──────────────────┐   tap mic (permission granted)   ┌────────────────────┐
│   idle           │ ───────────────────────────────► │   recording        │
│ (+ | textfield | │                                  │ (✕ | timer | wave | │
│  mic | send)     │ ◄────────────────────────────── │  stop)             │
└──────────────────┘   tap ✕ (cancel)                 └─────────┬──────────┘
                                                              │ tap stop
                                                              ▼
                                                    ┌──────────────────────┐
                                                    │   recorded           │
                                                    │ (✕ | file info | send)│
                                                    └───────────┬──────────┘
                                                              │ tap ✕ or send
                                                              ▼
                                                    back to idle
```

### Three visual states

1. **idle** — default `ChatInputBar`: `+` button, text field, mic button, send button.
2. **recording** — `✕` button, running timer, animated voice-wave, stop button. Send button hidden. Attach button hidden.
3. **recorded** — `✕` button, recorded file info (icon + duration), send button. Mic button hidden. Attach button hidden.

## Permission Handling

- Use `permission_handler` (`Permission.microphone`).
- On Android: request at runtime the first time the mic is tapped. `RECORD_AUDIO` must also be declared in `AndroidManifest.xml`.
- On iOS: request at runtime the first time the mic is tapped. `NSMicrophoneUsageDescription` must be declared in `Info.plist`.
- If the user previously denied permission, open the app settings screen (`openAppSettings()`).

## Platform Configuration

### Android — `android/app/src/main/AndroidManifest.xml`

Add inside `<manifest>` (as a sibling of the existing `<uses-permission>` entries):

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

### iOS — `ios/Runner/Info.plist`

Add a microphone usage description inside the top-level `<dict>`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>We need microphone access to record voice messages for the AI assistant.</string>
```

### iOS — `ios/Podfile`

The `record` package brings its own native pods that are automatically installed by `flutter_install_all_ios_pods`. No manual Podfile change is strictly required, but the deployment target must be `≥ 15.0` (already the case). Ensure `use_frameworks!` is present (already the case).

## Packages

| Package | Purpose | Status |
| --- | --- | --- |
| `permission_handler: ^13.0.2` | Runtime mic permission | Already in `pubspec.yaml` |
| `record: ^6.0.0` | Audio recording (cross-platform) | **Add** to `pubspec.yaml` |
| `path_provider: ^2.1.0` | Temp directory for the recording file | **Add** to `pubspec.yaml` |

> `record` (`pub.dev/packages/record`) is chosen because it provides a clean, single-call API (`start()` / `stop()`), supports both AAC/m4a output, and handles platform-specific setup internally. It does **not** require speech-to-text — it produces a file that can later be uploaded to the backend.

## Clean Architecture Layers

1. **Service** — `VoiceRecordingService` (`lib/core/services/voice_recording_service.dart`)
   - Wraps the `record` package.
   - `Future<bool> requestPermission()` — requests mic permission via `permission_handler`, opens app settings on permanent denial.
   - `Future<bool> startRecording()` — starts recording to a temp file.
   - `Future<String?> stopRecording()` — stops recording and returns the file path (or `null` on failure).
   - `void cancelRecording()` — stops and discards the recording.
   - `void dispose()` — cleans up the recorder.

2. **BLoC** — `VoiceRecordingBloc` (`lib/presentation/blocs/voice_recording/`)
   - **Events:** `VoiceRecordingStarted`, `VoiceRecordingStopped`, `VoiceRecordingCancelled`, `VoiceRecordingSent`, `VoiceRecordingTick` (internal — dispatched every second by the elapsed timer while recording).
   - **State:** `VoiceRecordingState` with `status` (`idle`, `requesting`, `recording`, `recorded`, `permissionDenied`), `elapsed` (`Duration`), `filePath` (`String?`).
   - Owns the `VoiceRecordingService` lifecycle and a `Timer` that ticks every second to update `elapsed`. The timer dispatches a `VoiceRecordingTick` event via `add()` rather than calling `emit` directly — see [Known Issues & Fixes](#known-issues--fixes).

3. **Widgets**
   - `VoiceWaveAnimation` — `lib/presentation/widgets/chat/voice_wave_animation.dart`: an animated row of vertical bars whose heights oscillate to visualize the recording. Uses a custom `AnimatedWidget` / `AnimationController`.
   - `ChatInputBar` — updated to accept the current `VoiceRecordingStatus` and render the correct layout. The parent (`AiAssistantScreen`) passes the `VoiceRecordingBloc` and reacts to state changes.

## UI / Layout Details

### Recording state
```
┌──────────────────────────────────────────────────┐
│  ✕        00:07  ▌▌▌▌▌▌▌▌▌▌              ⬛      │
│ (cancel)  (timer) (wave animation)       (stop)  │
└──────────────────────────────────────────────────┘
```
- Cancel button: circular, `Icons.close`, `AppColors.error` tint.
- Timer: monospace-style body text in `AppColors.textPrimary`.
- Wave: animated bars in `AppColors.primary`.
- Stop button: circular, `Icons.stop`, `AppColors.primary` background.

### Recorded state
```
┌──────────────────────────────────────────────────┐
│  ✕   🎵 Recorded voice (00:07)            ➤      │
│ (cancel) (file info)                    (send)  │
└──────────────────────────────────────────────────┘
```
- Cancel button: same as above.
- File info: `Icons.audio_file` + `"Recorded voice (mm:ss)"`.
- Send button: `Icons.send`, `AppColors.primary` background (always enabled — the recording exists).

## Integration Points

- `AiAssistantScreen` wraps `ChatInputBar` in a `BlocProvider<VoiceRecordingBloc>` and listens for `status == recorded` to send the file path as a "voice message" (placeholder for the eventual backend upload).
- On screen dispose, the BLoC is closed, which cancels any in-progress recording.

## Known Issues & Fixes

### `emit was called after an event handler completed normally` (`_AssertionError`)

**Symptom:** The first time the user grants microphone permission, the app crashes with:

```
_AssertionError ('package:bloc/src/emitter.dart': Failed assertion: line 114 pos 7: '!_isCompleted':
emit was called after an event handler completed normally.
```

**Root cause:** The elapsed timer (`Timer.periodic`) was started from inside the
`VoiceRecordingStarted` event handler and captured the handler's `Emitter<VoiceRecordingState>`
(the `emit` parameter). `emit` is only valid **while the event handler is running**; as soon as
`_onStarted` returns, `emit` is closed and any later call — including the timer callback that fires
one second later — triggers the assertion failure in the BLoC library.

This is a common BLoC pitfall: any asynchronous work that outlives the event handler must not use the
handler's `emit`. The library's `Emitter` is deliberately disabled after the handler completes so
that out-of-order or stray emissions don't corrupt state.

**Fix:** Instead of calling `emit` directly from the timer callback, the timer dispatches a new
internal `VoiceRecordingTick` event via `add()`. The BLoC registers a dedicated `on<VoiceRecordingTick>`
handler that safely increments `state.elapsed` using its own valid `emit`. This keeps all state
mutations inside the BLoC's serialized event queue, which is the correct pattern for timer-driven
updates in `flutter_bloc`.

```dart
// BAD — timer captures the handler's emit, which is closed after the handler returns.
void _startElapsedTimer(Emitter<VoiceRecordingState> emit) {
  _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
    emit(state.copyWith(elapsed: state.elapsed + const Duration(seconds: 1)));
  });
}

// GOOD — timer dispatches a fresh event; the tick handler's emit is valid.
void _startElapsedTimer() {
  _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
    if (!isClosed) {
      add(const VoiceRecordingTick());
    }
  });
}

void _onTick(VoiceRecordingTick event, Emitter<VoiceRecordingState> emit) {
  emit(state.copyWith(elapsed: state.elapsed + const Duration(seconds: 1)));
}
```

**Files affected:** `lib/presentation/blocs/voice_recording/voice_recording_event.dart` (added
`VoiceRecordingTick`) and `lib/presentation/blocs/voice_recording/voice_recording_bloc.dart`
(registered the tick handler and rewrote `_startElapsedTimer`).

## Implementation Checklist

- [ ] Add `record` and `path_provider` to `pubspec.yaml` and run `flutter pub get`.
- [ ] Add `RECORD_AUDIO` permission to `AndroidManifest.xml`.
- [ ] Add `NSMicrophoneUsageDescription` to `Info.plist`.
- [ ] Create `lib/core/services/voice_recording_service.dart`.
- [ ] Create `lib/presentation/blocs/voice_recording/voice_recording_event.dart`.
- [ ] Create `lib/presentation/blocs/voice_recording/voice_recording_state.dart`.
- [ ] Create `lib/presentation/blocs/voice_recording/voice_recording_bloc.dart`.
- [ ] Create `lib/presentation/widgets/chat/voice_wave_animation.dart`.
- [ ] Update `lib/presentation/widgets/chat/chat_input_bar.dart` to render the three states.
- [ ] Update `lib/presentation/screens/ai_assistant/ai_assistant_screen.dart` to wire the BLoC.
- [ ] Register `VoiceRecordingService` and `VoiceRecordingBloc` in `service_locator.dart`.
- [ ] Add voice-related strings to `app_strings.dart`.
- [ ] Run `flutter pub get` and verify the build.
