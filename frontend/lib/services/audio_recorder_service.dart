import 'dart:typed_data';

/// Captured microphone audio payload ready to send to `/api/voice/transcribe`.
class RecordedAudio {
  const RecordedAudio({
    required this.bytes,
    this.filename = 'recording.wav',
    this.mimeType = 'audio/wav',
  });

  final Uint8List bytes;
  final String filename;
  final String mimeType;
}

/// Structured recording error surfaced to the UI.
class RecordingException implements Exception {
  const RecordingException({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => 'RecordingException($code): $message';
}

/// Contract for device microphone capture.
/// Inject a platform recorder plugin implementation (e.g. `record`) when
/// running on Android/iOS hardware, or a fake in automated tests.
abstract class AudioRecorderService {
  bool get isRecording;
  Future<bool> requestPermission();
  Future<void> startRecording();
  Future<RecordedAudio> stopRecording();
  Future<void> cancel();
}

/// Honest default implementation used when no native recorder plugin package
/// has been added to `pubspec.yaml` yet. Never fabricates a fake recording.
class PlatformAudioRecorderService implements AudioRecorderService {
  @override
  bool get isRecording => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> startRecording() async {
    throw const RecordingException(
      code: 'RECORDER_NOT_AVAILABLE',
      message:
          'Device microphone recording requires adding a recorder plugin (e.g., record). Please type your question instead.',
    );
  }

  @override
  Future<RecordedAudio> stopRecording() async {
    throw const RecordingException(
      code: 'RECORDER_NOT_AVAILABLE',
      message: 'No active microphone recording.',
    );
  }

  @override
  Future<void> cancel() async {}
}
