
import 'dart:io';
import 'dart:typed_data';

import 'package:record/record.dart';

/// Captured microphone audio payload ready to send to `/api/voice/ask`.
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
  const RecordingException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() => 'RecordingException($code): $message';
}

/// Contract for device microphone capture.
abstract class AudioRecorderService {
  bool get isRecording;
  Future<bool> requestPermission();
  Future<void> startRecording();
  Future<RecordedAudio> stopRecording();
  Future<void> cancel();
}

/// Native microphone recorder using the `record` package.
class PlatformAudioRecorderService implements AudioRecorderService {
  final AudioRecorder _recorder = AudioRecorder();

  bool _isRecording = false;
  String? _recordingPath;

  @override
  bool get isRecording => _isRecording;

  @override
  Future<bool> requestPermission() async {
    return _recorder.hasPermission();
  }

  @override
  Future<void> startRecording() async {
    if (_isRecording) {
      throw const RecordingException(
        code: 'ALREADY_RECORDING',
        message: 'A recording is already in progress.',
      );
    }

    final hasPermission = await requestPermission();

    if (!hasPermission) {
      throw const RecordingException(
        code: 'MICROPHONE_PERMISSION_DENIED',
        message: 'Microphone permission is required to record audio.',
      );
    }

    final filename =
        'drishti_${DateTime.now().microsecondsSinceEpoch}.wav';

    _recordingPath =
        '${Directory.systemTemp.path}${Platform.pathSeparator}$filename';

    try {
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: _recordingPath!,
      );

      _isRecording = true;
    } catch (error) {
      _recordingPath = null;

      throw RecordingException(
        code: 'RECORDING_START_FAILED',
        message: 'Could not start microphone recording: $error',
      );
    }
  }

  @override
  Future<RecordedAudio> stopRecording() async {
    if (!_isRecording || _recordingPath == null) {
      throw const RecordingException(
        code: 'NO_ACTIVE_RECORDING',
        message: 'There is no active microphone recording.',
      );
    }

    final originalPath = _recordingPath!;

    try {
      final stoppedPath = await _recorder.stop();
      final filePath = stoppedPath ?? originalPath;
      final file = File(filePath);

      if (!await file.exists()) {
        throw const RecordingException(
          code: 'RECORDING_FILE_NOT_FOUND',
          message: 'The recorded audio file could not be found.',
        );
      }

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw const RecordingException(
          code: 'EMPTY_RECORDING',
          message: 'The microphone recording is empty.',
        );
      }

      return RecordedAudio(
        bytes: bytes,
        filename: 'recording.wav',
        mimeType: 'audio/wav',
      );
    } finally {
      _isRecording = false;
      _recordingPath = null;

      final file = File(originalPath);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  @override
  Future<void> cancel() async {
    if (!_isRecording) return;

    final path = _recordingPath;

    try {
      await _recorder.cancel();
    } finally {
      _isRecording = false;
      _recordingPath = null;

      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    }
  }
}
