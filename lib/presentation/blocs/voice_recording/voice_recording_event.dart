import 'package:equatable/equatable.dart';

/// Events handled by [VoiceRecordingBloc].
sealed class VoiceRecordingEvent extends Equatable {
  const VoiceRecordingEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the user taps the mic button.
///
/// The BLoC requests microphone permission and, if granted, transitions to
/// the [VoiceRecordingStatus.recording] state and starts the recorder.
class VoiceRecordingStarted extends VoiceRecordingEvent {
  const VoiceRecordingStarted();
}

/// Dispatched when the user taps the stop button while recording.
///
/// Stops the recorder and, on success, transitions to the
/// [VoiceRecordingStatus.recorded] state with the file path and total
/// elapsed duration.
class VoiceRecordingStopped extends VoiceRecordingEvent {
  const VoiceRecordingStopped();
}

/// Dispatched when the user taps the cancel (✕) button.
///
/// Cancels the in-progress recording (or discards the completed one) and
/// returns to the [VoiceRecordingStatus.idle] state.
class VoiceRecordingCancelled extends VoiceRecordingEvent {
  const VoiceRecordingCancelled();
}

/// Dispatched when the user taps the send button on a recorded clip.
///
/// Carries the absolute path of the recording file so the parent screen can
/// upload it. After handling this event the BLoC returns to the idle state.
class VoiceRecordingSent extends VoiceRecordingEvent {
  const VoiceRecordingSent(this.filePath);

  final String filePath;

  @override
  List<Object?> get props => [filePath];
}

/// Internal event dispatched every second by the elapsed-timer while a
/// recording is in progress.
///
/// The timer cannot use the [Emitter] captured by the
/// [VoiceRecordingStarted] handler because `emit` is only valid for the
/// duration of that handler. Instead the timer dispatches this event via
/// `add()`, and the [VoiceRecordingBloc]'s `on<VoiceRecordingTick>` handler
/// safely increments `elapsed` using its own `emit`.
class VoiceRecordingTick extends VoiceRecordingEvent {
  const VoiceRecordingTick();
}

/// Internal event dispatched by the `SpeechToTextService` partial-result
/// callback while a recording is in progress.
///
/// The callback runs outside any BLoC event handler (it fires from the
/// platform speech recognizer), so it cannot use a handler's [Emitter].
/// Dispatching this event via `add()` keeps the state mutation inside the
/// BLoC's serialized event queue — the same pattern used by
/// [VoiceRecordingTick]. It updates [VoiceRecordingState.transcribedText]
/// with the latest accumulated recognized text.
class VoiceRecordingPartial extends VoiceRecordingEvent {
  const VoiceRecordingPartial(this.text);

  final String text;

  @override
  List<Object?> get props => [text];
}
