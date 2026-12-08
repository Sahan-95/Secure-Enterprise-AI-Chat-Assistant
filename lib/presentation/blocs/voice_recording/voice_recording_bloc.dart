import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/speech_to_text_service.dart';
import '../../../core/services/voice_recording_service.dart';
import '../../../core/utils/constants/app_strings.dart';
import 'voice_recording_event.dart';
import 'voice_recording_state.dart';

/// BLoC that drives the voice-recording flow in the AI assistant chat
/// input bar.
///
/// It owns the [VoiceRecordingService] lifecycle (the audio file) and the
/// [SpeechToTextService] lifecycle (live on-device recognition), plus a
/// one-second [Timer] that ticks while recording so the UI can show a
/// running timer. The visual state is surfaced through
/// [VoiceRecordingState.status]; the audio file path produced by
/// [stopRecording] is carried in [VoiceRecordingState.filePath], and the
/// transcribed text from [SpeechToTextService.stopListening] is carried in
/// [VoiceRecordingState.transcribedText].
///
/// Speech recognition runs **in parallel** with the audio recording:
/// `startListening` is called right after `startRecording` succeeds, and
/// `stopListening` is called right after `stopRecording` returns. This is
/// because `speech_to_text` only recognizes live microphone input — it
/// cannot transcribe an existing audio file from disk.
///
/// Lifecycle:
///
/// ```
/// idle ──[VoiceRecordingStarted]──► recording ──[VoiceRecordingStopped]──► recorded
///   ▲                                  │                                       │
///   └──[VoiceRecordingCancelled]──────┘            └──[VoiceRecordingSent]──┘
/// ```
class VoiceRecordingBloc extends Bloc<VoiceRecordingEvent, VoiceRecordingState> {
  VoiceRecordingBloc({
    VoiceRecordingService? voiceRecordingService,
    SpeechToTextService? speechToTextService,
  })  : _voiceRecordingService = voiceRecordingService ?? VoiceRecordingService(),
        _speechToTextService = speechToTextService ?? SpeechToTextService(),
        super(const VoiceRecordingState()) {
    on<VoiceRecordingStarted>(_onStarted);
    on<VoiceRecordingStopped>(_onStopped);
    on<VoiceRecordingCancelled>(_onCancelled);
    on<VoiceRecordingSent>(_onSent);
    on<VoiceRecordingTick>(_onTick);
    on<VoiceRecordingPartial>(_onPartial);
  }

  final VoiceRecordingService _voiceRecordingService;
  final SpeechToTextService _speechToTextService;
  Timer? _elapsedTimer;

  @override
  Future<void> close() {
    _stopElapsedTimer();
    _speechToTextService.dispose();
    _voiceRecordingService.dispose();
    return super.close();
  }

  Future<void> _onStarted(
    VoiceRecordingStarted event,
    Emitter<VoiceRecordingState> emit,
  ) async {
    // Request the OS-level microphone permission.
    final result = await _voiceRecordingService.requestPermission();

    switch (result) {
      case MicPermissionResult.granted:
        // Permission granted — start the recorder.
        final started = await _voiceRecordingService.startRecording();
        if (!started) {
          emit(
            state.copyWith(
              status: VoiceRecordingStatus.idle,
              errorMessage: AppStrings.voiceRecordingFailed,
            ),
          );
          return;
        }

        // Start live on-device speech recognition in parallel with the
        // audio recording. `speech_to_text` cannot transcribe a file from
        // disk, so recognition must run while the mic is open.
        final speechReady = await _speechToTextService.initialize();
        if (speechReady) {
          await _speechToTextService.startListening(
            onPartialResult: (text) {
              if (!isClosed) {
                add(VoiceRecordingPartial(text));
              }
            },
          );
        }

        _startElapsedTimer();
        emit(
          state.copyWith(
            status: VoiceRecordingStatus.recording,
            elapsed: Duration.zero,
            filePath: null,
            transcribedText: null,
            errorMessage: null,
          ),
        );

      case MicPermissionResult.denied:
        emit(
          state.copyWith(
            status: VoiceRecordingStatus.permissionDenied,
            errorMessage: AppStrings.voiceRecordingPermissionDenied,
          ),
        );
        // Immediately return to idle so the UI can restore the default
        // layout after showing the snackbar.
        emit(state.copyWith(
          status: VoiceRecordingStatus.idle,
          errorMessage: AppStrings.voiceRecordingPermissionDenied,
        ));

      case MicPermissionResult.permanentlyDenied:
        // Open the OS settings page so the user can grant the permission
        // manually. Keep the UI in idle.
        await _voiceRecordingService.openSettings();
        emit(
          state.copyWith(
            status: VoiceRecordingStatus.idle,
            errorMessage: AppStrings.voiceRecordingPermissionDenied,
          ),
        );
    }
  }

  Future<void> _onStopped(
    VoiceRecordingStopped event,
    Emitter<VoiceRecordingState> emit,
  ) async {
    _stopElapsedTimer();

    final path = await _voiceRecordingService.stopRecording();
    final transcribed = await _speechToTextService.stopListening();

    if (path == null) {
      emit(
        state.copyWith(
          status: VoiceRecordingStatus.idle,
          elapsed: Duration.zero,
          filePath: null,
          transcribedText: null,
          errorMessage: AppStrings.voiceRecordingStopFailed,
        ),
      );
      return;
    }

    developer.log(
      'Recording saved to $path (${state.elapsed.inSeconds}s); '
      'transcribed: "${transcribed.isEmpty ? "<empty>" : transcribed}"',
      name: 'VoiceRecordingBloc',
    );

    emit(
      state.copyWith(
        status: VoiceRecordingStatus.recorded,
        filePath: path,
        transcribedText: transcribed,
      ),
    );
  }

  Future<void> _onCancelled(
    VoiceRecordingCancelled event,
    Emitter<VoiceRecordingState> emit,
  ) async {
    _stopElapsedTimer();

    // If we're mid-recording, discard the in-progress file.
    if (_voiceRecordingService.isRecording) {
      await _voiceRecordingService.cancelRecording();
    }
    // Tear down the speech recognizer and discard any partial text.
    await _speechToTextService.cancel();

    emit(
      const VoiceRecordingState(), // back to idle, clear everything
    );
  }

  Future<void> _onSent(
    VoiceRecordingSent event,
    Emitter<VoiceRecordingState> emit,
  ) async {
    // The parent screen reads [state.transcribedText] and
    // [state.filePath] before dispatching this event, so we just reset to
    // idle.
    emit(const VoiceRecordingState());
  }

  // -- Elapsed timer -----------------------------------------------------

  /// Increments the recording duration by one second.
  ///
  /// Dispatched by the [Timer.periodic] in [_startElapsedTimer] via
  /// `add()`, so it runs inside a proper event handler where `emit` is
  /// still valid — see the doc comment on [VoiceRecordingTick].
  void _onTick(
    VoiceRecordingTick event,
    Emitter<VoiceRecordingState> emit,
  ) {
    emit(state.copyWith(elapsed: state.elapsed + const Duration(seconds: 1)));
  }

  /// Updates the live transcribed text with the latest partial result.
  ///
  /// Dispatched by the `SpeechToTextService` partial-result callback via
  /// `add()`, so it runs inside a proper event handler where `emit` is
  /// still valid — see the doc comment on [VoiceRecordingPartial].
  void _onPartial(
    VoiceRecordingPartial event,
    Emitter<VoiceRecordingState> emit,
  ) {
    emit(state.copyWith(transcribedText: event.text));
  }

  void _startElapsedTimer() {
    _stopElapsedTimer();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) {
        add(const VoiceRecordingTick());
      }
    });
  }

  void _stopElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }
}
