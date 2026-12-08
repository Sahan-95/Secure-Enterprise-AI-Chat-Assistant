import 'package:equatable/equatable.dart';

/// Sentinel used by [VoiceRecordingState.copyWith] to distinguish "field not
/// passed, keep current value" from "field explicitly passed as null".
class _Unset {
  const _Unset();
}

const Object _unset = _Unset();

/// Status of the voice-recording flow.
///
/// The states form a linear progression:
///
/// ```
/// idle ──► recording ──► recorded ──► idle
///   ▲          │
///   └──────────┘  (cancel)
/// ```
enum VoiceRecordingStatus {
  /// The input bar shows the default text + mic + send layout.
  idle,

  /// The input bar shows the cancel + timer + wave + stop layout.
  recording,

  /// The input bar shows the cancel + recorded-file + send layout.
  recorded,

  /// The microphone permission was denied or permanently denied.
  ///
  /// This is a transient state — the BLoC immediately emits a
  /// [VoiceRecordingState.errorMessage] and returns to [idle] so the UI
  /// can display a snackbar while restoring the default layout.
  permissionDenied,
}

/// State managed by [VoiceRecordingBloc].
class VoiceRecordingState extends Equatable {
  const VoiceRecordingState({
    this.status = VoiceRecordingStatus.idle,
    this.elapsed = Duration.zero,
    this.filePath,
    this.transcribedText,
    this.errorMessage,
  });

  /// Current status of the voice-recording flow.
  final VoiceRecordingStatus status;

  /// Elapsed time of the in-progress recording.
  final Duration elapsed;

  /// Absolute path of the most recent recording file.
  ///
  /// Only non-null when [status] is [VoiceRecordingStatus.recorded].
  final String? filePath;

  /// Text transcribed from the recorded audio by the on-device speech
  /// recognizer (`SpeechToTextService`).
  ///
  /// Accumulated while recording and finalized when the user taps stop.
  /// Only non-null when [status] is [VoiceRecordingStatus.recorded]. The
  /// parent screen reads this value when the user taps send and forwards
  /// it to the AI assistant BLoC as a regular text message.
  final String? transcribedText;

  /// Human-readable error message shown when permission is denied or a
  /// recording fails.
  final String? errorMessage;

  /// Returns `true` when a recording is currently in progress.
  bool get isRecording => status == VoiceRecordingStatus.recording;

  /// Returns `true` when a recording has been completed and is ready to
  /// be sent.
  bool get isRecorded => status == VoiceRecordingStatus.recorded;

  /// Returns `true` when the input bar should show the default idle layout.
  bool get isIdle => status == VoiceRecordingStatus.idle;

  /// Formats [elapsed] as `mm:ss`.
  String get formattedElapsed {
    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  VoiceRecordingState copyWith({
    VoiceRecordingStatus? status,
    Duration? elapsed,
    Object? filePath = _unset,
    Object? transcribedText = _unset,
    String? errorMessage,
  }) {
    return VoiceRecordingState(
      status: status ?? this.status,
      elapsed: elapsed ?? this.elapsed,
      filePath: identical(filePath, _unset)
          ? this.filePath
          : filePath as String?,
      transcribedText: identical(transcribedText, _unset)
          ? this.transcribedText
          : transcribedText as String?,
      // Preserves the original design intent: any state update clears a
      // stale error unless the caller explicitly passes a new one.
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    elapsed,
    filePath,
    transcribedText,
    errorMessage,
  ];
}
