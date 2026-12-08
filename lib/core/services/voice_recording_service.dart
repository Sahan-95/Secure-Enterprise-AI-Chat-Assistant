import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// Result of a permission request.
enum MicPermissionResult {
  /// Permission was granted and recording can start.
  granted,

  /// Permission was permanently denied and the user must open OS settings.
  permanentlyDenied,

  /// Permission was denied (but can be asked again).
  denied,
}

/// A thin, testable wrapper around the [record] package and
/// [permission_handler] used by the voice-recording feature.
///
/// The service is intentionally stateless between calls — all recording
/// state (elapsed time, status) lives in the BLoC. This class only exposes
/// the side-effecting operations: requesting permission, starting, stopping
/// and cancelling a recording.
class VoiceRecordingService {
  VoiceRecordingService({AudioRecorder? recorder}) : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  bool _isRecording = false;

  /// Returns `true` if a recording is currently in progress.
  bool get isRecording => _isRecording;

  /// Requests microphone permission from the OS.
  ///
  /// On Android and iOS this displays the native permission dialog the first
  /// time it is called. On subsequent calls it returns the cached status
  /// without showing a dialog, unless the user previously denied with the
  /// "don't ask again" option — in which case [requestPermission] returns
  /// [MicPermissionResult.permanentlyDenied] and the caller should open the
  /// app settings page.
  Future<MicPermissionResult> requestPermission() async {
    final status = await Permission.microphone.request();

    switch (status) {
      case PermissionStatus.granted:
      case PermissionStatus.limited:
        return MicPermissionResult.granted;
      case PermissionStatus.permanentlyDenied:
        return MicPermissionResult.permanentlyDenied;
      case PermissionStatus.denied:
      case PermissionStatus.restricted:
      case PermissionStatus.provisional:
        return MicPermissionResult.denied;
    }
  }

  /// Opens the device's app settings page so the user can grant the
  /// microphone permission manually.
  Future<void> openSettings() => openAppSettings();

  /// Starts a new recording.
  ///
  /// Returns `true` if the recorder started successfully, `false` otherwise.
  /// The recording is written to a temporary file in the platform's cache
  /// directory using the AAC encoder inside an `.m4a` container — a format
  /// supported on both Android and iOS.
  Future<bool> startRecording() async {
    if (_isRecording) {
      developer.log(
        'startRecording called while already recording — ignoring.',
        name: 'VoiceRecordingService',
      );
      return false;
    }

    try {
      final dir = await getTemporaryDirectory();
      final filePath =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder.start(
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 44100,
          bitRate: 128000,
        ),
        path: filePath,
      );

      _isRecording = true;
      return true;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to start recording',
        name: 'VoiceRecordingService',
        error: e,
        stackTrace: stackTrace,
      );
      _isRecording = false;
      return false;
    }
  }

  /// Stops the active recording and returns the file path, or `null` if
  /// no recording was in progress or the file could not be produced.
  Future<String?> stopRecording() async {
    if (!_isRecording) {
      developer.log(
        'stopRecording called while not recording — ignoring.',
        name: 'VoiceRecordingService',
      );
      return null;
    }

    try {
      final path = await _recorder.stop();
      _isRecording = false;
      if (path != null && !File(path).existsSync()) {
        developer.log(
          'Recording file does not exist at $path',
          name: 'VoiceRecordingService',
        );
        return null;
      }
      return path;
    } catch (e, stackTrace) {
      developer.log(
        'Failed to stop recording',
        name: 'VoiceRecordingService',
        error: e,
        stackTrace: stackTrace,
      );
      _isRecording = false;
      return null;
    }
  }

  /// Cancels the active recording, discarding the file.
  Future<void> cancelRecording() async {
    if (!_isRecording) return;

    try {
      final path = await _recorder.stop();
      _isRecording = false;
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (e, stackTrace) {
      developer.log(
        'Failed to cancel recording',
        name: 'VoiceRecordingService',
        error: e,
        stackTrace: stackTrace,
      );
      _isRecording = false;
    }
  }

  /// Releases all native resources held by the recorder.
  ///
  /// Safe to call multiple times; does nothing after the first call.
  Future<void> dispose() async {
    if (_isRecording) {
      await cancelRecording();
    }
    await _recorder.dispose();
  }
}
