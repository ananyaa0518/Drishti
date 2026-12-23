import 'dart:convert';
import 'dart:typed_data';

import 'package:just_audio/just_audio.dart' as ja;

import '../data/repositories/api_repositories.dart';

class AudioPlaybackResult {
  const AudioPlaybackResult({
    required this.audioAvailable,
    required this.playbackStarted,
    this.provider = 'unknown',
    this.note,
    this.errorMessage,
  });

  final bool audioAvailable;
  final bool playbackStarted;
  final String provider;
  final String? note;
  final String? errorMessage;
}

abstract class AudioBytePlayer {
  Future<void> playWavBytes(Uint8List bytes, {double speed = 1.0});
  Future<void> pause();
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioBytePlayer implements AudioBytePlayer {
  JustAudioBytePlayer() : _player = ja.AudioPlayer();

  final ja.AudioPlayer _player;

  @override
  Future<void> playWavBytes(
    Uint8List bytes, {
    double speed = 1.0,
  }) async {
    final encoded = base64Encode(bytes);

    await _player.setUrl('data:audio/wav;base64,$encoded');
    await _player.setSpeed(speed.clamp(0.5, 2.0));
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}

class AudioService {
  AudioService(
    this._voiceRepo, {
    AudioBytePlayer? player,
  }) : _player = player ?? JustAudioBytePlayer();

  final ApiVoiceRepository _voiceRepo;
  final AudioBytePlayer _player;

  bool _isPlaying = false;
  Uint8List? _lastAudioBytes;
  double _lastSpeed = 1.0;

  bool get isPlaying => _isPlaying;

  bool get hasReplayableAudio => _lastAudioBytes != null;

  /// Requests TTS from the backend and plays the returned audio.
  Future<AudioPlaybackResult> playSpokenText(
    String spokenText, {
    String language = 'en-IN',
    double speechSpeed = 1.0,
  }) async {
    _isPlaying = false;

    final result = await _voiceRepo.synthesize(
      spokenText: spokenText,
      language: language,
      speechSpeed: speechSpeed,
    );

    final provider = result['provider'] as String? ?? 'unknown';
    final available = result['audio_available'] as bool? ?? false;
    final b64 = result['audio_base64'] as String?;
    final note = result['note'] as String?;

    if (!available || b64 == null || b64.isEmpty) {
      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        provider: provider,
        note: note ?? 'Audio is not available from provider ($provider).',
      );
    }

    Uint8List bytes;

    try {
      bytes = base64Decode(b64);
    } catch (_) {
      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        provider: provider,
        errorMessage: 'Failed to decode audio returned by the backend.',
      );
    }

    try {
      _lastAudioBytes = bytes;
      _lastSpeed = speechSpeed;

      await _player.playWavBytes(
        bytes,
        speed: speechSpeed,
      );

      _isPlaying = true;

      return AudioPlaybackResult(
        audioAvailable: true,
        playbackStarted: true,
        provider: provider,
      );
    } catch (_) {
      _isPlaying = false;

      return AudioPlaybackResult(
        audioAvailable: true,
        playbackStarted: false,
        provider: provider,
        errorMessage: 'Unable to play the generated audio on this device.',
      );
    }
  }

  /// Plays Base64 audio received directly from the combined voice endpoint.
  ///
  /// This avoids making another TTS request when /api/voice/ask
  /// has already generated the tutor's audio.
  Future<AudioPlaybackResult> playAudioBytes({
    required String audioBase64,
    String provider = 'unknown',
    double speechSpeed = 1.0,
  }) async {
    _isPlaying = false;

    try {
      final bytes = base64Decode(audioBase64);

      if (bytes.isEmpty) {
        return AudioPlaybackResult(
          audioAvailable: false,
          playbackStarted: false,
          provider: provider,
          note: 'The returned audio is empty.',
        );
      }

      _lastAudioBytes = bytes;
      _lastSpeed = speechSpeed;

      await _player.playWavBytes(
        bytes,
        speed: speechSpeed,
      );

      _isPlaying = true;

      return AudioPlaybackResult(
        audioAvailable: true,
        playbackStarted: true,
        provider: provider,
      );
    } catch (_) {
      _isPlaying = false;

      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        provider: provider,
        errorMessage: 'Unable to decode or play the generated audio.',
      );
    }
  }

  Future<void> pause() async {
    await _player.pause();
    _isPlaying = false;
  }

  /// Replays the most recently generated or received audio.
  Future<void> replay() async {
    final bytes = _lastAudioBytes;

    if (bytes == null) return;

    await _player.playWavBytes(
      bytes,
      speed: _lastSpeed,
    );

    _isPlaying = true;
  }

  Future<void> stop() async {
    await _player.stop();
    _isPlaying = false;
  }

  Future<void> dispose() async {
    _isPlaying = false;
    await _player.dispose();
  }
}