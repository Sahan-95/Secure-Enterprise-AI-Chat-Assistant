import 'dart:async';
import 'dart:developer' as developer;

import 'package:speech_to_text/speech_to_text.dart';

/// Callback invoked with the accumulated recognized text each time the
/// recognizer emits a partial result.
typedef SpeechPartialResultCallback = void Function(String text);

/// A thin, testable wrapper around the `speech_to_text` package.
///
/// `speech_to_text` only performs **live microphone recognition** — it
/// cannot transcribe an existing audio file from disk. The service
/// therefore exposes a start/stop style API that the `VoiceRecordingBloc`
/// drives in parallel with `VoiceRecordingService`: [startListening] is
/// called when the recording starts and [stopListening] is called when the
/// user taps the stop button, finalizing the accumulated recognized text.
///
/// The service is stateful between [startListening] and [stopListening]:
/// it owns the accumulator that joins partial results into a single
/// string. It never throws — recognition failures are surfaced via the
/// wrapped [SpeechToText]'s `hasError`/`lastError`, which the caller
/// checks after [stopListening] returns.
class SpeechToTextService {
  SpeechToTextService({SpeechToText? speech})
    : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;

  /// Whether [initialize] has been called successfully at least once.
  bool _initialized = false;

  /// Whether a listening session is currently active.
  bool _isListening = false;

  /// Accumulator for the recognized words across partial-result callbacks.
  StringBuffer _recognized = StringBuffer();

  /// Returns `true` if a listening session is currently in progress.
  bool get isListening => _isListening;

  /// Returns `true` if the recognizer reported an error during the last
  /// listening session.
  bool get hasError => _speech.hasError;

  /// The last error reported by the recognizer, or `null` if none.
  String? get lastErrorMessage =>
      _speech.lastError?.errorMsg;

  /// Initializes the speech recognizer.
  ///
  /// Triggers the native speech-recognition permission prompt the first
  /// time it is called on iOS/Android. Idempotent — safe to call multiple
  /// times; subsequent calls are no-ops once the recognizer is ready.
  ///
  /// Returns `true` if the recognizer is ready to listen, `false` if the
  /// device does not support speech recognition or the user denied
  /// permission.
  Future<bool> initialize() async {
    if (_initialized && _speech.isAvailable) return true;

    try {
      final ok = await _speech.initialize(
        onError: (error) => developer.log(
          'Speech recognition error: ${error.errorMsg} '
          '(${error.permanent ? "permanent" : "temporary"})',
          name: 'SpeechToTextService',
        ),
        debugLogging: false,
      );
      _initialized = ok;
      return ok;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to initialize speech recognizer',
        name: 'SpeechToTextService',
        error: e,
        stackTrace: stackTrace,
      );
      _initialized = false;
      return false;
    }
  }

  /// Starts a live recognition session.
  ///
  /// [onPartialResult] is invoked with the accumulated recognized text each
  /// time the recognizer emits a partial result, so the caller can surface
  /// live partial transcription on the UI if desired.
  ///
  /// Returns `true` if listening started successfully, `false` if the
  /// recognizer could not be started (not available, already listening,
  /// or [initialize] has not succeeded).
  Future<bool> startListening({SpeechPartialResultCallback? onPartialResult}) async {
    if (_isListening) {
      developer.log(
        'startListening called while already listening — ignoring.',
        name: 'SpeechToTextService',
      );
      return false;
    }
    if (!_initialized || !_speech.isAvailable) {
      final ready = await initialize();
      if (!ready) return false;
    }

    _recognized = StringBuffer();

    try {
      await _speech.listen(
        onResult: (result) {
          // The plugin delivers the full recognized text for the current
          // utterance in `result.recognizedWords` on each callback.
          // Replace the accumulator so partial corrections (the recognizer
          // revising earlier words as more audio arrives) are honoured.
          _recognized = StringBuffer(result.recognizedWords);
          final text = _recognized.toString().trim();
          if (text.isNotEmpty) {
            onPartialResult?.call(text);
          }
        },
        listenOptions: SpeechListenOptions(
          // Dictation is tuned for longer spoken content (sentences /
          // paragraphs) which matches the voice-message use case better
          // than the default `confirmation` mode (short commands).
          listenMode: ListenMode.dictation,
          partialResults: true,
          // Cancel automatically on a permanent error so the caller's
          // `stopListening` is not blocked on a dead session.
          cancelOnError: true,
        ),
      );
      _isListening = true;
      return true;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to start listening',
        name: 'SpeechToTextService',
        error: e,
        stackTrace: stackTrace,
      );
      _isListening = false;
      return false;
    }
  }

  /// Stops the active listening session and returns the finalized
  /// recognized text (trimmed).
  ///
  /// Safe to call when not listening — returns an empty string in that case.
  Future<String> stopListening() async {
    if (!_isListening) {
      return _recognized.toString().trim();
    }

    try {
      await _speech.stop();
    } catch (e, stackTrace) {
      developer.log(
        'Failed to stop listening',
        name: 'SpeechToTextService',
        error: e,
        stackTrace: stackTrace,
      );
    }
    _isListening = false;
    return _recognized.toString().trim();
  }

  /// Cancels any in-progress listening session and clears the accumulator.
  ///
  /// Unlike [stopListening], the recognized text accumulated so far is
  /// discarded — used when the user taps the cancel (✕) button.
  Future<void> cancel() async {
    if (!_isListening) {
      _recognized = StringBuffer();
      return;
    }
    try {
      await _speech.cancel();
    } catch (e, stackTrace) {
      developer.log(
        'Failed to cancel listening',
        name: 'SpeechToTextService',
        error: e,
        stackTrace: stackTrace,
      );
    }
    _isListening = false;
    _recognized = StringBuffer();
  }

  /// Releases the recognizer's native resources.
  ///
  /// Safe to call multiple times.
  void dispose() {
    if (_isListening) {
      // Fire-and-forget the cancel; the native side will tear down its
      // listener during dispose() regardless.
      _speech.cancel().catchError((Object e) {
        developer.log(
          'Error cancelling during dispose',
          name: 'SpeechToTextService',
          error: e,
        );
        return;
      });
    }
    _isListening = false;
    _recognized = StringBuffer();
  }
}
